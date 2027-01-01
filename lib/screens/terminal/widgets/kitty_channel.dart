import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../providers/ssh_provider.dart';
import '../../../providers/tmux_provider.dart';
import '../../../services/ssh/ssh_client.dart';
import '../../../services/tmux/kitty_stream.dart';
import 'kitty_images.dart';

class TerminalGraphics extends ConsumerWidget {
  const TerminalGraphics({
    super.key,
    required this.enabled,
    required this.onControlEvent,
    required this.child,
  });

  final bool enabled;
  final ValueChanged<TmuxControlEvent> onControlEvent;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final target = ref.watch(
      tmuxProvider.select((s) => (s.activeSessionName, s.activePaneId)),
    );
    final ssh = ref.watch(sshProvider.notifier);
    final client = ref.watch(
      sshProvider.select(
        (s) => s.isConnected && !s.isReconnecting ? ssh.client : null,
      ),
    );
    return KittyChannel(
      client: enabled ? client : null,
      onControlEvent: onControlEvent,
      session: target.$1,
      pane: target.$2,
      child: child,
    );
  }
}

class KittyChannel extends StatefulWidget {
  const KittyChannel({
    super.key,
    required this.client,
    required this.session,
    required this.pane,
    this.onControlEvent,
    required this.child,
  });

  final SshClient? client;
  final String? session;
  final String? pane;
  final ValueChanged<TmuxControlEvent>? onControlEvent;
  final Widget child;

  @override
  State<KittyChannel> createState() => _KittyChannelState();
}

class _KittyChannelState extends State<KittyChannel>
    with WidgetsBindingObserver {
  StreamSubscription<Uint8List>? _subscription;
  KittyStream? _parser;
  final _panes = <String?, KittyImages>{};
  late KittyImages _images;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    _foreground = lifecycle == null || lifecycle == AppLifecycleState.resumed;
    _selectPane();
    _listen();
  }

  void _selectPane() {
    final pane = widget.pane;
    _images = _panes.remove(pane) ?? KittyImages();
    _panes[pane] = _images;
    _images.onMemoryChanged = _trim;
    if (_panes.length > 8) _panes.remove(_panes.keys.first)!.dispose();
  }

  void _trim() {
    var remaining = kKittyDecodedCacheBytes;
    for (final images in _panes.values.toList().reversed) {
      if (images.decodedBytes > remaining) {
        images.onMemoryChanged = null;
        images.trimTo(remaining);
        images.onMemoryChanged = _trim;
      }
      remaining -= images.decodedBytes;
    }
  }

  void _clear() {
    for (final images in _panes.values) {
      images.dispose();
    }
    _panes.clear();
  }

  void _listen() {
    final client = widget.client;
    final session = widget.session;
    final pane = widget.pane;
    if (!_foreground || client == null || session == null || pane == null) {
      return;
    }
    _parser = KittyStream(
      pane,
      _images.accept,
      onControlEvent: widget.onControlEvent,
    );
    if (_subscription != null) {
      widget.onControlEvent?.call(TmuxControlEvent.output);
      return;
    }
    // A control session reports every pane. A pane switch needs a fresh
    // parser, not a new SSH channel. omp may not retransmit on return.
    _subscription = client
        .watchTmuxOutput(session)
        .listen(
          (bytes) => _parser?.add(bytes),
          // Graphics are optional; never turn a rejected attach into an SSH retry.
          onError: (Object _) => _stop(),
          onDone: _stop,
          cancelOnError: true,
        );
  }

  void _stop() {
    if (_subscription != null) {
      widget.onControlEvent?.call(TmuxControlEvent.closed);
    }
    _parser = null;
    unawaited(_subscription?.cancel());
    _subscription = null;
  }

  @override
  void didUpdateWidget(KittyChannel oldWidget) {
    super.didUpdateWidget(oldWidget);
    final ownerChanged =
        oldWidget.client != widget.client ||
        oldWidget.session != widget.session;
    if (!ownerChanged && oldWidget.pane == widget.pane) return;
    if (ownerChanged || widget.pane == null) _stop();
    if (ownerChanged) _clear();
    _selectPane();
    _listen();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final foreground = state == AppLifecycleState.resumed;
    if (_foreground == foreground) return;
    _foreground = foreground;
    if (foreground) {
      _listen();
    } else {
      _stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KittyImageScope(images: _images, child: widget.child);
}
