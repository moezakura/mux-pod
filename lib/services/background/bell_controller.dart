import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../l10n/l10n_lookup.dart';
import '../../providers/connection_provider.dart';
import '../../providers/settings_provider.dart';
import '../../screens/connections/connection_session_operations.dart';
import '../backend/backend_type.dart';
import '../network/network_monitor.dart';
import '../tmux/bell.dart';
import 'bell_monitor.dart';
import 'bell_notifications.dart';
import 'foreground_task_service.dart';

final bellProvider = NotifierProvider<BellController, Map<String, BellStatus>>(
  BellController.new,
);

class BellController extends Notifier<Map<String, BellStatus>> {
  static const _key = 'tmuxBellConnections';
  final _notifications = BellNotifications();
  final _service = SshForegroundTaskService();
  final _monitors = <String, BellMonitor>{};
  final _targets = <String, Connection>{};
  final _enabled = <String>{};
  late final NetworkMonitor _network;
  late final SharedPreferences _prefs;
  Future<void> _queue = Future.value();
  bool _loaded = false;
  bool _attached = true;
  bool _holding = false;
  void Function(String, BellTarget?)? onOpen;

  @override
  Map<String, BellStatus> build() {
    _network = ref.read(networkMonitorProvider);
    final subscription = _network.changes.listen((_) {
      for (final watcher in _monitors.values) {
        watcher.setOnline(_network.isOnline);
      }
    });
    ref.listen(connectionsProvider, (_, _) => _sync());
    ref.onDispose(() {
      subscription.cancel();
      _notifications.dispose();
      onOpen = null;
      unawaited(_release());
    });
    _queue = _load();
    return const {};
  }

  Future<void> _load() async {
    _prefs = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    _enabled.addAll(_prefs.getStringList(_key) ?? const []);
    _loaded = true;
    await _reconcile();
    if (ref.mounted) await _notifications.initialize(_open);
  }

  void setAttached(bool attached) {
    _attached = attached;
    _sync();
  }

  void _sync() {
    if (!_loaded) return;
    _queue = _queue.then((_) => _reconcile());
  }

  void toggle(String id, bool value) {
    _queue = _queue.then((_) async {
      if (!ref.mounted) return;
      if (value) {
        if (!await _service.requestPermissions()) {
          _status(id, BellStatus.denied);
          return;
        }
        if (!ref.mounted) return;
        if (_monitors.containsKey(id)) await _remove(id);
        _enabled.add(id);
      } else {
        _enabled.remove(id);
        if (ref.mounted) state = {...state}..remove(id);
      }
      await _prefs.setStringList(_key, _enabled.toList());
      await _reconcile();
    });
  }

  void _status(String id, BellStatus value) {
    if (ref.mounted) state = {...state, id: value};
  }

  Future<void> _remove(String id) async {
    _targets.remove(id);
    await _monitors.remove(id)?.stop();
    if (ref.mounted) state = {...state}..remove(id);
  }

  Future<void> _release() async {
    await Future.wait(_monitors.keys.toList().map(_remove));
    if (_holding) {
      _holding = false;
      await _service.monitorBells(null);
    }
  }

  Future<void> _reconcile() async {
    if (!ref.mounted || !_attached) return _release();
    final saved = ref.read(connectionsProvider);
    if (saved.isLoading) return;
    final pending = _pending;
    if (pending != null) {
      _pending = null;
      _open(pending.$1, pending.$2, pending.$3);
    }
    if (saved.error != null) return _release();
    final targets = {
      for (final c in saved.connections)
        if (_enabled.contains(c.id) &&
            c.multiplexer.backend == BackendType.tmux)
          c.id: c,
    };
    if (targets.length != _enabled.length && saved.warning == null) {
      _enabled.retainAll(targets.keys);
      await _prefs.setStringList(_key, _enabled.toList());
    }
    for (final id in _monitors.keys.toList()) {
      final c = targets[id];
      final old = _targets[id]!;
      if (c == null ||
          (!identical(c, old) && c.lastConnectedAt == old.lastConnectedAt)) {
        await _remove(id);
      } else {
        _targets[id] = c;
      }
    }
    if (targets.isEmpty || !ref.mounted) return _release();
    if (!await _service.canStartService() ||
        !await _notifications.available()) {
      await _release();
      for (final id in targets.keys) {
        _status(id, BellStatus.denied);
      }
      return;
    }
    if (!_holding) {
      try {
        _holding = await _service.monitorBells(lookupL10n());
      } on PlatformException {
        _holding = false;
      }
      if (!_holding) {
        for (final id in targets.keys) {
          _status(id, BellStatus.failed);
        }
        return;
      }
    }
    if (!ref.mounted || !_attached) return _release();
    for (final c in targets.values) {
      final id = c.id;
      if (_monitors.containsKey(id)) continue;
      _targets[id] = c;
      _monitors[id] = BellMonitor(
        open: () => _events(c),
        onStatus: (s) => _status(id, s),
        onBell: (event) => unawaited(_notify(id, event)),
      )..setOnline(_network.isOnline);
    }
  }

  Stream<BellEvent> _events(Connection c) async* {
    final client = await ConnectionSessionOperations().connect(
      connection: c,
      l10n: lookupL10n(),
      acceptNewHostKeys: false,
      globalKeepAliveTimeoutSeconds: ref
          .read(settingsProvider)
          .keepAliveTimeoutSeconds,
    );
    try {
      if (!ref.mounted ||
          !_enabled.contains(c.id) ||
          !_attached ||
          !_network.isOnline) {
        return;
      }
      yield* watchBells(
        client,
        onReady: () => _status(c.id, BellStatus.listening),
      );
    } finally {
      await client.dispose();
    }
  }

  Future<void> _notify(String id, BellEvent event) async {
    final connection = _targets[id];
    if (connection == null ||
        !_enabled.contains(id) ||
        event.windowName.trim().isEmpty) {
      return;
    }
    try {
      await _notifications.show(
        connectionId: id,
        sessionId: event.sessionId,
        windowId: event.windowId,
        title: '${connection.name} · ${event.sessionName}',
        body: '${event.windowIndex}: ${event.windowName}',
      );
    } on PlatformException {
      _sync();
    }
  }

  (String, String, String)? _pending;
  void _open(String id, String session, String window) {
    if (!ref.mounted) return;
    final saved = ref.read(connectionsProvider);
    if (!_attached || saved.isLoading) {
      _pending = (id, session, window);
      return;
    }
    final available =
        _enabled.contains(id) &&
        saved.connections.any(
          (c) => c.id == id && c.multiplexer.backend == BackendType.tmux,
        );
    onOpen?.call(id, available ? (sessionId: session, windowId: window) : null);
  }
}
