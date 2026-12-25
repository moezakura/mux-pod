import 'dart:async';

import 'package:dartssh2/dartssh2.dart';
// ignore: implementation_imports
import 'package:dartssh2/src/ssh_channel.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/ssh_client_fakes.dart';

class _Exec extends FakeInteractiveSession {
  @override
  final _Channel channel = _Channel();
}

class _Channel implements SSHChannel {
  final closed = Completer<void>();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);

  @override
  Future<void> close() async {
    closed.complete();
  }
}

class _Transport extends FakeRawSshClient {
  final pending = Completer<SSHSession>();
  late String command;

  @override
  Future<SSHSession> execute(
    String command, {
    SSHPtyConfig? pty,
    SSHX11Config? x11,
    Map<String, String>? environment,
  }) {
    this.command = command;
    return pending.future;
  }
}

void main() {
  for (final early in [true, false]) {
    test(
      'cancelling tmux output ${early ? 'before open' : 'when idle'} closes only the auxiliary channel',
      () async {
        final transport = _Transport()..authentication.complete();
        final client = SshClient(
          connectionFactory: (_, _, _, _, ready, _) async {
            ready();
            return (socket: FakeSocket(), client: transport);
          },
        );
        addTearDown(client.dispose);
        await client.connect(
          host: 'host',
          port: 22,
          username: 'user',
          options: SshConnectOptions(password: 'pw'),
          lightweight: true,
        );
        final session = _Exec();
        final received = <int>[];
        final subscription = client
            .watchTmuxOutput(r"a'$(id)")
            .listen(received.addAll);
        // tmux 3.8 checks send-keys against the attached client's flags,
        // even when input comes from a separate SSH exec channel.
        expect(
          transport.command,
          contains('attach-session -E -f ignore-size -t '),
        );
        expect(transport.command, endsWith(r"-t '=a'\''$(id)'"));
        if (early) await subscription.cancel();
        transport.pending.complete(session);
        if (!early) {
          session.emitData([0, 255, 27]);
          await Future<void>.delayed(Duration.zero);
          expect(received, [0, 255, 27]);
          await subscription.cancel();
        }
        await session.channel.closed.future.timeout(const Duration(seconds: 1));
        expect(client.isConnected, isTrue);
        expect(transport.closed, isFalse);
      },
    );
  }
}
