import 'dart:async';
import 'dart:io';

import '../ssh/ssh_client.dart';
import '../tmux/bell.dart';
import 'power_policy.dart';

typedef BellReady = void Function(Future<bool> Function() probe);

enum BellStatus { starting, listening, offline, retrying, failed, denied }

/// One subscription per server. Serialize cancellation so network flaps cannot
/// leave two remote hooks registered for the same connection.
class BellMonitor {
  BellMonitor({
    required this.open,
    required this.onStatus,
    required this.onBell,
  });
  BellMonitor.ssh({
    required Future<SshClient> Function() connect,
    required this.onStatus,
    required this.onBell,
  }) {
    open = (ready) => _events(connect, ready);
  }

  late final Stream<BellEvent> Function(BellReady ready) open;
  SshClient? _terminal;
  bool _rejected = false;
  Completer<SshClient?>? _pending;

  Future<SshClient?> _acquire(Future<SshClient> Function() connect) {
    final pending = _pending = Completer<SshClient?>();
    connect().then(
      (client) async {
        if (pending.isCompleted) {
          await client.dispose();
        } else {
          pending.complete(client);
        }
      },
      onError: (Object error, StackTrace stack) {
        if (!pending.isCompleted) pending.completeError(error, stack);
      },
    );
    return pending.future;
  }

  // A failed or pre-handover socket stays excluded until the terminal
  // publishes a different client. Never close the terminal's transport.
  void setTerminal(SshClient? client) {
    if (_stopped || identical(client, _terminal)) return;
    final wasBorrowing = _terminal != null && !_rejected;
    _terminal = client;
    _rejected = false;
    if (_online != true || (!wasBorrowing && client == null)) return;
    _cancel();
    _delay = 5;
    unawaited(_start());
  }

  Stream<BellEvent> _events(
    Future<SshClient> Function() connect,
    BellReady ready,
  ) async* {
    final generation = _generation;
    final borrowed = _rejected ? null : _terminal;
    final client = borrowed ?? await _acquire(connect);
    _pending = null;
    if (client == null) return;
    try {
      if (_generation != generation) return;
      yield* watchBells(
        client,
        onReady: () => ready(() async {
          if (borrowed != null &&
              client.isConnected &&
              client.maintenanceEnabled) {
            return true;
          }
          return client.probeTransport();
        }),
      );
    } finally {
      if (borrowed == null) await client.dispose();
    }
  }

  final void Function(BellStatus) onStatus;
  final void Function(BellEvent) onBell;
  StreamSubscription<BellEvent>? _stream;
  Timer? _retry;
  Timer? _idle;
  NetworkKind _kind = NetworkKind.unknown;
  int _delay = 5;
  bool? _online;
  bool _stopped = false;
  int _generation = 0;
  Future<void> _closing = Future.value();

  void setOnline(bool online, {NetworkKind kind = NetworkKind.unknown}) {
    if (_stopped) return;
    final handover = online && _online == true && kind != _kind;
    if (_online == online && !handover) return;
    if ((handover || !online) && _terminal != null) _rejected = true;
    if (handover) _cancel();
    _kind = kind;
    _online = online;
    _delay = 5;
    if (!online) {
      _cancel();
      onStatus(BellStatus.offline);
    } else {
      unawaited(_start());
    }
  }

  Future<void> _start() async {
    final generation = ++_generation;
    await _closing;
    if (_generation != generation) return;
    onStatus(BellStatus.starting);
    void ended([Object? error]) {
      if (_generation != generation) return;
      _cancel();
      if (_terminal != null && !_rejected) {
        _rejected = true;
        unawaited(_start());
        return;
      }
      final cause = error is SshConnectionError ? error.cause : error;
      if (error is SshAuthenticationError ||
          (cause != null &&
              cause is! IOException &&
              cause is! TimeoutException)) {
        _stopped = true;
        onStatus(BellStatus.failed);
        return;
      }
      onStatus(BellStatus.retrying);
      _retry = Timer(Duration(seconds: _delay), _start);
      _delay = (_delay * 2).clamp(5, 1800);
    }

    Future<bool> Function()? check;
    void armProbe() {
      final probe = check;
      if (probe == null) return;
      _idle?.cancel();
      _idle = Timer(const Duration(minutes: 5), () async {
        _idle = null;
        final alive = await probe();
        if (_generation != generation || _idle != null) return;
        if (!alive) {
          ended();
          return;
        }
        _delay = 5;
        armProbe();
      });
    }

    try {
      _stream =
          open((probe) {
            if (_generation != generation) return;
            check = probe;
            armProbe();
            onStatus(BellStatus.listening);
          }).listen(
            (event) {
              if (_generation != generation) return;
              _delay = 5;
              armProbe();
              onBell(event);
            },
            onError: (Object e) => ended(e),
            onDone: ended,
            cancelOnError: true,
          );
    } catch (error) {
      ended(error);
    }
  }

  void _cancel() {
    _generation++;
    final pending = _pending;
    if (pending != null && !pending.isCompleted) pending.complete(null);
    _pending = null;
    _retry?.cancel();
    _idle?.cancel();
    _idle = null;
    final subscription = _stream;
    _stream = null;
    if (subscription != null) {
      _closing = _close(subscription);
    }
  }

  Future<void> _close(StreamSubscription<BellEvent> subscription) async {
    try {
      await subscription.cancel();
    } on IOException {
      // The transport may already be closed after a network loss.
    }
  }

  Future<void> stop() {
    _stopped = true;
    _cancel();
    return _closing;
  }
}
