import 'dart:async';
import 'dart:io';

import '../connection_error.dart';
import '../ssh/ssh_authentication_error.dart';
import '../tmux/bell.dart';

enum BellStatus { starting, listening, offline, retrying, failed, denied }

/// One subscription per server. Serialize cancellation so network flaps cannot
/// leave two remote hooks registered for the same connection.
class BellMonitor {
  BellMonitor({
    required this.open,
    required this.onStatus,
    required this.onBell,
  });
  final Stream<BellEvent> Function() open;
  final void Function(BellStatus) onStatus;
  final void Function(BellEvent) onBell;
  StreamSubscription<BellEvent>? _stream;
  Timer? _retry;
  int _delay = 5;
  bool? _online;
  bool _stopped = false;
  int _generation = 0;
  Future<void> _closing = Future.value();

  void setOnline(bool online) {
    if (_stopped || _online == online) return;
    _online = online;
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
      _delay = (_delay * 2).clamp(5, 300);
    }

    try {
      _stream = open().listen(
        (event) {
          if (_generation != generation) return;
          _delay = 5;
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
    _retry?.cancel();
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
