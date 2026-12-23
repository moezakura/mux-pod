// P5: SshConnectionOrchestrator テスト（計画 §L4 テスト10・新規）。
// 責務: 再接続（reconnectConnection）時に 1 回目の connect と同一の
// proxy・keepalive 上書き値付き options が再使用されること。
// private フィールド _lastOptions は参照せず、fake SshClient が再接続時に
// 受け取る options の振る舞いで検証する。
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/providers/ssh_connection_orchestrator.dart';
import 'package:flutter_muxpod/providers/ssh_state.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';

/// connect に渡された options を記録する fake SshClient。
class RecordingSshClient extends SshClient {
  final connects = <SshConnectOptions>[];
  var failNextConnect = false;
  int disconnectCalls = 0;
  int disposeCalls = 0;
  int startShellCalls = 0;
  Completer<void>? connectStarted;
  Completer<void>? connectGate;

  @override
  Future<void> connect({
    required String host,
    required int port,
    required String username,
    required SshConnectOptions options,
    bool lightweight = false,
    AppLocalizations? l10n,
  }) async {
    connects.add(options);
    final started = connectStarted;
    if (started != null && !started.isCompleted) started.complete();
    final gate = connectGate;
    if (gate != null) await gate.future;
    if (failNextConnect) {
      failNextConnect = false;
      throw SshConnectionError('first attempt fails');
    }
  }

  @override
  Future<void> startShell([ShellOptions options = const ShellOptions()]) async {
    startShellCalls++;
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
  }

  @override
  Future<void> dispose() async {
    disposeCalls++;
  }
}

class _FakeForegroundService {
  bool running = false;
  String? connectionName;
  Completer<void>? startStarted;
  Completer<void>? startGate;

  Future<void> start(String name) async {
    if (running) return;
    connectionName = name;
    final gate = startGate;
    if (gate != null) {
      startGate = null;
      final started = startStarted;
      if (started != null && !started.isCompleted) started.complete();
      await gate.future;
    }
    running = true;
  }

  Future<void> stop() async {
    if (!running) return;
    running = false;
    connectionName = null;
  }
}

void main() {
  group('SshConnectionOrchestrator reconnect options (Issue #56)', () {
    test(
      'reconnectConnection reuses the same proxy and keepalive options',
      () async {
        var state = const SshState();
        final first = RecordingSshClient();
        final second = RecordingSshClient();
        // 1 回目の connect は失敗させ、その後の reconnect で 2 台目を使う
        first.failNextConnect = true;
        final created = <RecordingSshClient>[first, second];

        final orchestrator = SshConnectionOrchestrator(
          getState: () => state,
          updateState: (reducer) => state = reducer(state),
          requestReconnect: () async => true,
          shouldScheduleNextAttempt: () => false,
          onLastConnected: (_) {},
          startForeground: (_, _, _) async {},
          stopForeground: () async {},
          clientFactory: () => created.removeAt(0),
        );

        final connection = Connection(
          id: 'c1',
          name: 'Server',
          host: 'target.test',
          port: 22,
          username: 'user',
          createdAt: DateTime(2025, 1, 1),
        );
        final proxy = SshProxyOptions(
          hops: const [
            SshProxyHop(
              host: 'hop0.test',
              port: 2222,
              username: 'j0',
              password: 'jpw',
            ),
          ],
          forwardHost: 'target.test',
          forwardPort: 22,
        );
        final options = SshConnectOptions(
          password: 'pw',
          proxy: proxy,
          keepAliveTimeoutSeconds: 25,
        );

        await orchestrator.connectWithoutShell(connection, options);
        expect(first.connects, hasLength(1));
        expect(first.connects.single.proxy, same(proxy));
        expect(first.connects.single.keepAliveTimeoutSeconds, 25);
        // 1 回目は失敗させる（connectWithoutShell は失敗しても options を
        // キャッシュ済みであることが再接続の前提）

        // 切断検知を擬似的に起こして再接続
        state = state.copyWith(connectionState: SshConnectionState.error);
        orchestrator.onDisconnectDetected?.call();

        final reconnected = await orchestrator.reconnectConnection();
        expect(reconnected, isTrue);
        expect(second.connects, hasLength(1));
        // 再接続でも同一の proxy・keepalive 上書き値付き options が使われる
        expect(identical(second.connects.single, options), isTrue);
        expect(second.connects.single.proxy, same(proxy));
        expect(second.connects.single.keepAliveTimeoutSeconds, 25);
      },
    );

    test(
      'explicit disconnect clears cached target and blocks reconnect',
      () async {
        var state = const SshState();
        final client = RecordingSshClient();
        var created = 0;
        final orchestrator = SshConnectionOrchestrator(
          getState: () => state,
          updateState: (reducer) => state = reducer(state),
          requestReconnect: () async => true,
          shouldScheduleNextAttempt: () => false,
          onLastConnected: (_) {},
          startForeground: (_, _, _) async {},
          stopForeground: () async {},
          clientFactory: () {
            created++;
            return client;
          },
        );
        final connection = Connection(
          id: 'c1',
          name: 'Server',
          host: 'target.test',
          port: 22,
          username: 'user',
          createdAt: DateTime(2025, 1, 1),
        );
        await orchestrator.connectWithoutShell(
          connection,
          SshConnectOptions(password: 'pw'),
        );
        expect(orchestrator.hasCachedConnection, isTrue);

        await orchestrator.disconnect();

        expect(orchestrator.hasCachedConnection, isFalse);
        expect(await orchestrator.reconnectConnection(), isFalse);
        expect(created, 1, reason: 'no new client after explicit disconnect');
        expect(state.connectionState, SshConnectionState.disconnected);
      },
    );

    test('explicit disconnect cancels an in-flight reconnect', () async {
      var state = const SshState();
      final first = RecordingSshClient();
      final second = RecordingSshClient()
        ..connectStarted = Completer<void>()
        ..connectGate = Completer<void>();
      final created = <RecordingSshClient>[first, second];
      final orchestrator = SshConnectionOrchestrator(
        getState: () => state,
        updateState: (reducer) => state = reducer(state),
        requestReconnect: () async => true,
        shouldScheduleNextAttempt: () => false,
        onLastConnected: (_) {},
        startForeground: (_, _, _) async {},
        stopForeground: () async {},
        clientFactory: () => created.removeAt(0),
      );
      final connection = Connection(
        id: 'c1',
        name: 'Server',
        host: 'target.test',
        port: 22,
        username: 'user',
        createdAt: DateTime(2025, 1, 1),
      );
      await orchestrator.connectWithoutShell(
        connection,
        SshConnectOptions(password: 'pw'),
      );

      final pending = orchestrator.reconnectConnection();
      await second.connectStarted!.future;
      await orchestrator.disconnect();
      second.connectGate!.complete();

      expect(await pending, isFalse);
      expect(state.connectionState, SshConnectionState.disconnected);
      expect(state.isReconnecting, isFalse);
    });
  });

  group('SshConnectionOrchestrator initial connection cancellation', () {
    Connection connection(String id, {String name = 'Server'}) => Connection(
      id: id,
      name: name,
      host: 'target.test',
      port: 22,
      username: 'user',
      createdAt: DateTime(2025, 1, 1),
    );

    for (final shell in [false, true]) {
      final mode = shell ? 'connect' : 'connectWithoutShell';
      test('disconnect cancels pending $mode without late success', () async {
        var state = const SshState();
        final client = RecordingSshClient()
          ..connectStarted = Completer<void>()
          ..connectGate = Completer<void>();
        final foreground = _FakeForegroundService();
        final lastConnected = <String>[];
        final orchestrator = SshConnectionOrchestrator(
          getState: () => state,
          updateState: (reducer) => state = reducer(state),
          requestReconnect: () async => true,
          shouldScheduleNextAttempt: () => false,
          onLastConnected: lastConnected.add,
          startForeground: (name, _, _) => foreground.start(name),
          stopForeground: foreground.stop,
          clientFactory: () => client,
        );

        final connect = shell
            ? orchestrator.connect(
                connection('c1'),
                SshConnectOptions(password: 'pw'),
              )
            : orchestrator.connectWithoutShell(
                connection('c1'),
                SshConnectOptions(password: 'pw'),
              );
        await client.connectStarted!.future;
        final disconnect = orchestrator.disconnect();
        client.connectGate!.complete();
        await connect;
        await disconnect;

        expect(state.connectionState, SshConnectionState.disconnected);
        expect(state.error, isNull);
        expect(state.isReconnecting, isFalse);
        expect(lastConnected, isEmpty);
        expect(client.startShellCalls, 0);
        expect(foreground.running, isFalse);
        expect(foreground.connectionName, isNull);
        expect(orchestrator.client, isNull);
        expect(orchestrator.hasCachedConnection, isFalse);
        expect(client.disposeCalls, greaterThan(0));
      });
    }

    test(
      'stale connect failure cannot clobber a newer successful connect',
      () async {
        var state = const SshState();
        final first = RecordingSshClient()
          ..failNextConnect = true
          ..connectStarted = Completer<void>()
          ..connectGate = Completer<void>();
        final second = RecordingSshClient();
        final created = <RecordingSshClient>[first, second];
        final foreground = _FakeForegroundService();
        final lastConnected = <String>[];
        final orchestrator = SshConnectionOrchestrator(
          getState: () => state,
          updateState: (reducer) => state = reducer(state),
          requestReconnect: () async => true,
          shouldScheduleNextAttempt: () => false,
          onLastConnected: lastConnected.add,
          startForeground: (name, _, _) => foreground.start(name),
          stopForeground: foreground.stop,
          clientFactory: () => created.removeAt(0),
        );

        final oldConnect = orchestrator.connectWithoutShell(
          connection('old', name: 'Old'),
          SshConnectOptions(password: 'old'),
        );
        await first.connectStarted!.future;
        final newConnect = orchestrator.connectWithoutShell(
          connection('new', name: 'New'),
          SshConnectOptions(password: 'new'),
        );
        await pumpEventQueue();
        first.connectGate!.complete();
        await oldConnect;
        await newConnect;

        expect(state.connectionState, SshConnectionState.connected);
        expect(state.error, isNull);
        expect(orchestrator.client, same(second));
        expect(orchestrator.lastConnection?.id, 'new');
        expect(lastConnected, ['new']);
        expect(foreground.running, isTrue);
        expect(foreground.connectionName, 'New');
        expect(second.disconnectCalls, 0);
        expect(second.disposeCalls, 0);
        expect(first.disposeCalls, greaterThan(0));
      },
    );

    for (final withSuccessor in [false, true]) {
      test(
        withSuccessor
            ? 'pending foreground startup after disconnect keeps replacement service'
            : 'pending foreground startup after disconnect leaves service stopped',
        () async {
          var state = const SshState();
          final first = RecordingSshClient();
          final second = RecordingSshClient();
          final created = <RecordingSshClient>[first, second];
          final foreground = _FakeForegroundService();
          final firstForegroundStarted = Completer<void>();
          final firstForegroundGate = Completer<void>();
          foreground
            ..startStarted = firstForegroundStarted
            ..startGate = firstForegroundGate;

          final orchestrator = SshConnectionOrchestrator(
            getState: () => state,
            updateState: (reducer) => state = reducer(state),
            requestReconnect: () async => true,
            shouldScheduleNextAttempt: () => false,
            onLastConnected: (_) {},
            startForeground: (name, _, _) => foreground.start(name),
            stopForeground: foreground.stop,
            clientFactory: () => created.removeAt(0),
          );

          final oldConnect = orchestrator.connectWithoutShell(
            connection('old', name: 'Old'),
            SshConnectOptions(password: 'old'),
          );
          await firstForegroundStarted.future;
          final disconnect = orchestrator.disconnect();
          final replacementConnect = withSuccessor
              ? orchestrator.connectWithoutShell(
                  connection('new', name: 'Replacement'),
                  SshConnectOptions(password: 'new'),
                )
              : null;
          await pumpEventQueue();
          firstForegroundGate.complete();
          await oldConnect;
          await disconnect;
          if (replacementConnect != null) {
            await replacementConnect;
          }

          if (withSuccessor) {
            expect(state.connectionState, SshConnectionState.connected);
            expect(state.error, isNull);
            expect(state.isReconnecting, isFalse);
            expect(orchestrator.client, same(second));
            expect(orchestrator.lastConnection?.id, 'new');
            expect(foreground.running, isTrue);
            expect(foreground.connectionName, 'Replacement');
            expect(second.disconnectCalls, 0);
            expect(second.disposeCalls, 0);
          } else {
            expect(state.connectionState, SshConnectionState.disconnected);
            expect(state.error, isNull);
            expect(orchestrator.client, isNull);
            expect(foreground.running, isFalse);
            expect(foreground.connectionName, isNull);
          }
          expect(first.disposeCalls + first.disconnectCalls, greaterThan(0));
        },
      );
    }
  });
}
