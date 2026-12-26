import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/providers/ssh_provider.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';

import 'fake_ssh_client.dart';

/// [SshNotifier] をオーバーライドし、ネットワーク監視や再接続を行わず
/// [FakeSshClient] を返すようにするスタブ。
class FakeSshNotifier extends SshNotifier {
  @override
  SshClient? client;

  FakeSshNotifier({this.client});

  Connection? lastConnectConnection;
  SshConnectOptions? lastConnectOptions;
  int connectWithoutShellCalls = 0;
  int reconnectCalls = 0;
  int verifyOrReconnectCalls = 0;
  bool reconnectResult = false;

  @override
  SshState build() => SshState(
    connectionState: client != null
        ? SshConnectionState.connected
        : SshConnectionState.disconnected,
  );

  @override
  Future<void> connect(Connection connection, SshConnectOptions options) async {
    client ??= FakeSshClient();
    final effectiveOptions = options.multiplexer != null
        ? options
        : SshConnectOptions(
            password: options.password,
            privateKey: options.privateKey,
            passphrase: options.passphrase,
            multiplexer: connection.multiplexer,
            timeout: options.timeout,
            acceptNewHostKeys: options.acceptNewHostKeys,
          );
    _applyMultiplexerToFakeClient(client!, effectiveOptions);
    state = state.copyWith(connectionState: SshConnectionState.connected);
  }

  @override
  Future<void> connectWithoutShell(
    Connection connection,
    SshConnectOptions options,
  ) async {
    connectWithoutShellCalls++;
    lastConnectConnection = connection;
    lastConnectOptions = options;
    client ??= FakeSshClient();
    final effectiveOptions = options.multiplexer != null
        ? options
        : SshConnectOptions(
            password: options.password,
            privateKey: options.privateKey,
            passphrase: options.passphrase,
            multiplexer: connection.multiplexer,
            timeout: options.timeout,
            acceptNewHostKeys: options.acceptNewHostKeys,
          );
    _applyMultiplexerToFakeClient(client!, effectiveOptions);
    state = state.copyWith(connectionState: SshConnectionState.connected);
  }

  void _applyMultiplexerToFakeClient(
    SshClient client,
    SshConnectOptions options,
  ) {
    if (client is! FakeSshClient) return;
    final executablePath = options.multiplexer?.executablePath;
    if (executablePath == null || executablePath.isEmpty) return;
    client
      ..userExecutablePath = executablePath
      ..executablePath = executablePath;
  }

  @override
  Future<void> disconnect() async {
    await client?.dispose();
    client = null;
    if (ref.mounted) {
      state = state.copyWith(connectionState: SshConnectionState.disconnected);
    }
  }

  @override
  Future<bool> reconnect() async {
    reconnectCalls++;
    state = state.copyWith(connectionState: SshConnectionState.disconnected);
    return reconnectResult;
  }

  @override
  Future<bool> reconnectNow() async => false;

  @override
  Future<void> verifyOrReconnect() async {
    verifyOrReconnectCalls++;
  }
}
