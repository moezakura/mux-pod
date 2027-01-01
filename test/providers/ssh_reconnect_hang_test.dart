import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/providers/connection.dart';
import 'package:flutter_muxpod/providers/ssh_connection_orchestrator.dart';
import 'package:flutter_muxpod/providers/ssh_reconnect_policy.dart';
import 'package:flutter_muxpod/providers/ssh_state.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';

class _ScriptedClient extends SshClient {
  _ScriptedClient({this.hangConnect = false, this.throwOnDispose = false});

  final bool hangConnect;
  final bool throwOnDispose;
  final StreamController<SshConnectionState> _states =
      StreamController<SshConnectionState>.broadcast();
  Completer<void>? connectStarted;
  Completer<void>? connectGate;
  int connects = 0;
  int disposes = 0;

  @override
  Stream<SshConnectionState> get connectionStateStream => _states.stream;

  @override
  Future<void> connect({
    required String host,
    required int port,
    required String username,
    required SshConnectOptions options,
    bool lightweight = false,
    dynamic l10n,
  }) async {
    connects++;
    final started = connectStarted;
    if (started != null && !started.isCompleted) started.complete();
    final gate = connectGate;
    if (gate != null) await gate.future;
    if (hangConnect) {
      await Completer<void>().future;
    }
  }

  @override
  Future<void> dispose() async {
    disposes++;
    if (throwOnDispose) {
      throw StateError('transport already closed');
    }
  }
}

SshConnectionOrchestrator _orchestrator(
  List<_ScriptedClient> clients,
  SshState Function() getState,
  void Function(SshState Function(SshState)) updateState,
) {
  return SshConnectionOrchestrator(
    getState: getState,
    updateState: updateState,
    requestReconnect: () async => false,
    shouldScheduleNextAttempt: () => false,
    onLastConnected: (_) {},
    startForeground: (_, _, _) async {},
    stopForeground: () async {},
    clientFactory: () {
      final client = clients.removeAt(0);
      return client;
    },
  );
}

Connection _connection() => Connection(
  id: 'c1',
  name: 'server',
  host: 'target.test',
  port: 22,
  username: 'tester',
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  test('reconnect attempt times out when SSH handshake hangs', () async {
    var state = const SshState();
    final clients = [_ScriptedClient(), _ScriptedClient(hangConnect: true)];
    final orchestrator = _orchestrator(
      clients,
      () => state,
      (update) => state = update(state),
    );
    addTearDown(orchestrator.dispose);
    await orchestrator.connectWithoutShell(
      _connection(),
      SshConnectOptions(timeout: 1),
    );
    expect(state.isConnected, isTrue);

    final result = await orchestrator.reconnectConnection().timeout(
      const Duration(seconds: 4),
    );
    expect(result, isFalse);
    expect(state.hasError, isTrue);
    expect(state.isConnected, isFalse);
    expect(state.isReconnecting, isFalse);
  });

  test('reconnect succeeds even if old client dispose throws', () async {
    var state = const SshState();
    final clients = [_ScriptedClient(throwOnDispose: true), _ScriptedClient()];
    final orchestrator = _orchestrator(
      clients,
      () => state,
      (update) => state = update(state),
    );
    addTearDown(orchestrator.dispose);
    await orchestrator.connectWithoutShell(
      _connection(),
      SshConnectOptions(timeout: 1),
    );
    expect(state.isConnected, isTrue);

    final ok = await orchestrator.reconnectConnection().timeout(
      const Duration(seconds: 2),
    );
    expect(ok, isTrue);
    expect(state.isConnected, isTrue);
  });

  test('reconnectNow marks isReconnecting before first await so poll cannot '
      'schedule a duplicate reconnect', () async {
    var state = const SshState();
    final first = _ScriptedClient();
    final second = _ScriptedClient()
      ..connectStarted = Completer<void>()
      ..connectGate = Completer<void>();
    final clients = [first, second];
    final orchestrator = _orchestrator(
      clients,
      () => state,
      (update) => state = update(state),
    );
    final policy = SshReconnectPolicy(
      reconnectAction: () => orchestrator.reconnectConnection(),
      forceReconnectAction: () => orchestrator.reconnectConnection(force: true),
      hasLastConnection: () => orchestrator.hasCachedConnection,
      getState: () => state,
      updateState: (update) => state = update(state),
    );
    addTearDown(policy.stop);
    addTearDown(orchestrator.dispose);
    await orchestrator.connectWithoutShell(
      _connection(),
      SshConnectOptions(timeout: 2),
    );

    final pending = policy.reconnectNow();
    expect(
      state.isReconnecting,
      isTrue,
      reason: 'polling must see in-flight reconnect before first await',
    );
    await second.connectStarted!.future;

    // Mirrors SessionPollEngine.pollPaneContent: while reconnect is in
    // flight it must not call attemptReconnect()/policy.reconnect().
    if (!state.isReconnecting) {
      unawaited(policy.reconnect());
    }

    second.connectGate!.complete();
    expect(await pending.timeout(const Duration(seconds: 1)), isTrue);
    expect(state.isConnected, isTrue);
    expect(state.isReconnecting, isFalse);

    // A stale policy timer must not tear down the fresh connection.
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(second.disposes, 0);
    expect(state.isConnected, isTrue);
  });

  test(
    'offline reconnect keeps waiting-for-network state for auto-resume',
    () async {
      var state = const SshState();
      final clients = [_ScriptedClient()];
      final orchestrator = _orchestrator(
        clients,
        () => state,
        (update) => state = update(state),
      );
      addTearDown(orchestrator.dispose);
      await orchestrator.connectWithoutShell(
        _connection(),
        SshConnectOptions(timeout: 2),
      );
      state = state.copyWith(isNetworkAvailable: false);

      final ok = await orchestrator.reconnectConnection();
      expect(ok, isFalse);
      expect(state.isPaused, isTrue);
      expect(state.isReconnecting, isTrue);
      expect(state.isWaitingForNetwork, isTrue);
    },
  );

  test('successful reconnect cancels a stale policy timer', () async {
    var state = const SshState();
    final first = _ScriptedClient();
    final second = _ScriptedClient()
      ..connectStarted = Completer<void>()
      ..connectGate = Completer<void>();
    final clients = [first, second];
    final orchestrator = _orchestrator(
      clients,
      () => state,
      (update) => state = update(state),
    );
    late final SshReconnectPolicy policy;
    policy = SshReconnectPolicy(
      reconnectAction: () async {
        final connected = await orchestrator.reconnectConnection();
        if (connected) policy.notifyReconnectSucceeded();
        return connected;
      },
      forceReconnectAction: () async {
        final connected = await orchestrator.reconnectConnection(force: true);
        if (connected) policy.notifyReconnectSucceeded();
        return connected;
      },
      hasLastConnection: () => orchestrator.hasCachedConnection,
      getState: () => state,
      updateState: (update) => state = update(state),
    );
    addTearDown(policy.stop);
    addTearDown(orchestrator.dispose);
    await orchestrator.connectWithoutShell(
      _connection(),
      SshConnectOptions(timeout: 2),
    );

    final force = policy.reconnectNow();
    await second.connectStarted!.future;
    // Simulate a stale timer scheduled while the manual reconnect is pending.
    final stale = policy.reconnect();

    second.connectGate!.complete();
    expect(await force.timeout(const Duration(seconds: 1)), isTrue);
    expect(await stale.timeout(const Duration(seconds: 1)), isTrue);
    expect(state.isConnected, isTrue);
    expect(state.isReconnecting, isFalse);

    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(second.disposes, 0);
    expect(state.isConnected, isTrue);
    expect(clients, isEmpty);
  });

  test('manual reconnectNow supersedes a hung in-flight reconnect', () async {
    var state = const SshState();
    final clients = [
      _ScriptedClient(),
      _ScriptedClient(hangConnect: true),
      _ScriptedClient(),
    ];
    final orchestrator = _orchestrator(
      clients,
      () => state,
      (update) => state = update(state),
    );
    final policy = SshReconnectPolicy(
      reconnectAction: () => orchestrator.reconnectConnection(),
      forceReconnectAction: () => orchestrator.reconnectConnection(force: true),
      hasLastConnection: () => orchestrator.hasCachedConnection,
      getState: () => state,
      updateState: (update) => state = update(state),
    );
    addTearDown(policy.stop);
    addTearDown(orchestrator.dispose);
    await orchestrator.connectWithoutShell(
      _connection(),
      SshConnectOptions(timeout: 2),
    );

    // Auto-reconnect attempt is in flight and hangs in the SSH handshake.
    final hungAttempt = orchestrator.reconnectConnection();
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final retried = await policy.reconnectNow().timeout(
      const Duration(seconds: 1),
    );
    expect(retried, isTrue);
    expect(state.isConnected, isTrue);

    // The detached attempt must time out without overwriting the healthy state.
    expect(await hungAttempt.timeout(const Duration(seconds: 3)), isFalse);
    expect(state.isConnected, isTrue);
  });
}
