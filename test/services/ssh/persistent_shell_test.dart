import 'dart:async';
import 'dart:typed_data';

import 'package:dartssh2/dartssh2.dart';
// ignore: implementation_imports
import 'package:dartssh2/src/ssh_channel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/services/ssh/persistent_shell.dart';
import 'package:flutter_muxpod/services/tmux/tmux_backend.dart';

class _FakeSSHSession implements SSHSession {
  final _stdout = StreamController<Uint8List>.broadcast();
  final _stderr = StreamController<Uint8List>.broadcast();
  final _stdin = StreamController<Uint8List>();
  final written = <Uint8List>[];
  bool closed = false;
  @override
  late final _FakeSSHChannel channel = _FakeSSHChannel(this);

  void emitStdout(String value) =>
      _stdout.add(Uint8List.fromList(value.codeUnits));

  void emitError(Object error) => _stdout.addError(error);

  Future<void> finishStdout() => _stdout.close();

  @override
  Stream<Uint8List> get stdout => _stdout.stream;

  @override
  Stream<Uint8List> get stderr => _stderr.stream;

  @override
  StreamSink<Uint8List> get stdin => _stdin.sink;

  @override
  Future<void> get done => Completer<void>().future;

  @override
  int? get exitCode => null;

  @override
  SSHSessionExitSignal? get exitSignal => null;

  @override
  void write(Uint8List data) {
    written.add(data);
  }

  @override
  void close() {
    _markClosed();
  }

  void _markClosed() {
    closed = true;
    _stdout.close();
    _stderr.close();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSSHChannel implements SSHChannel {
  _FakeSSHChannel(this._session);

  final _FakeSSHSession _session;

  @override
  Future<void> close() async {
    _session._markClosed();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeSSHClient implements SSHClient {
  _FakeSSHClient();

  final sessions = <_FakeSSHSession>[_FakeSSHSession()];
  int shellCalls = 0;
  SSHPtyConfig? lastPty;

  _FakeSSHSession get _session => sessions.last;

  @override
  Future<SSHSession> shell({
    SSHPtyConfig? pty = const SSHPtyConfig(),
    SSHX11Config? x11,
    Map<String, String>? environment,
  }) async {
    shellCalls++;
    lastPty = pty;
    // 再起動（timeout 後の再作成）時は新しい session を返す。
    if (shellCalls > sessions.length) {
      sessions.add(_FakeSSHSession());
    }
    return _session;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.isGetter && invocation.memberName == #done) {
      return Completer<void>().future;
    }
    if (invocation.isGetter && invocation.memberName == #isClosed) {
      return false;
    }
    return null;
  }
}

void main() {
  group('PersistentShell', () {
    test('PersistentShellError toString', () {
      final e = PersistentShellError('test');
      expect(e.toString(), 'PersistentShellError: test');
    });

    test('start sets isStarted', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      expect(shell.isStarted, isFalse);
      await shell.start();
      expect(shell.isStarted, isTrue);
      expect(client.shellCalls, 1);
      expect(client.lastPty?.type, 'dumb');
      expect(client.lastPty?.width, 200);
      expect(client.lastPty?.height, 50);
      expect(client._session.written, hasLength(2));
      expect(
        String.fromCharCodes(client._session.written.first),
        'exec bash --norc\n',
      );
      final initialization = String.fromCharCodes(client._session.written.last);
      expect(initialization, contains('HISTFILE=/dev/null'));
      expect(initialization, contains('stty -echo'));
      await shell.dispose();
    });

    test('start is idempotent', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();
      await shell.start();
      expect(shell.isStarted, isTrue);
      expect(client.shellCalls, 1);
      await shell.dispose();
    });

    test(
      'exec writes unpredictable framed markers and extracts framed output',
      () async {
        final client = _FakeSSHClient();
        final shell = PersistentShell(client);
        await shell.start();

        final resultFuture = shell.exec('whoami');
        final command = String.fromCharCodes(client._session.written.last);
        final markerId = RegExp(
          r'START_([0-9a-f]{16})',
        ).firstMatch(command)!.group(1)!;
        expect(
          command,
          contains("printf '\\x01###START_$markerId###\\x01\\n'"),
        );
        expect(command, contains('; whoami;'));
        expect(command, contains("printf '\\x01###END_$markerId###\\x01\\n'"));

        final secondClient = _FakeSSHClient();
        final secondShell = PersistentShell(secondClient);
        await secondShell.start();
        final secondResult = secondShell.exec('whoami');
        final secondCommand = String.fromCharCodes(
          secondClient._session.written.last,
        );
        final secondMarkerId = RegExp(
          r'START_([0-9a-f]{16})',
        ).firstMatch(secondCommand)!.group(1)!;
        expect(secondMarkerId, isNot(markerId));
        secondClient._session.emitStdout(
          '\x01###START_$secondMarkerId###\x01\nsecond\n'
          '\x01###END_$secondMarkerId###\x01\n',
        );
        expect(await secondResult, 'second');
        await secondShell.dispose();

        client._session.emitStdout(
          '\x01###START_$markerId###\x01\r\nalice\r\n'
          '\x01###END_$markerId###\x01\r\n',
        );

        expect(await resultFuture, 'alice');
        await shell.dispose();
      },
    );

    test('stdout completion and errors fail a pending command', () async {
      final doneClient = _FakeSSHClient();
      final doneShell = PersistentShell(doneClient);
      await doneShell.start();
      final doneResult = doneShell.exec('slow');
      await doneClient._session.finishStdout();
      await expectLater(
        doneResult,
        throwsA(
          predicate((e) => e.toString().contains('Shell session closed')),
        ),
      );

      final errorClient = _FakeSSHClient();
      final errorShell = PersistentShell(errorClient);
      await errorShell.start();
      final errorResult = errorShell.exec('slow');
      errorClient._session.emitError('boom');
      await expectLater(
        errorResult,
        throwsA(predicate((e) => e.toString().contains('Shell error: boom'))),
      );
      await errorShell.dispose();
    });

    test('exec throws before start', () async {
      final shell = PersistentShell(_FakeSSHClient());
      await expectLater(
        shell.exec('whoami'),
        throwsA(isA<PersistentShellError>()),
      );
    });

    test('sendNoWait writes to session', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();
      shell.sendNoWait('C-c');
      expect(client._session.written, hasLength(3));
      final last = String.fromCharCodes(client._session.written.last);
      expect(last, 'C-c\n');
      await shell.dispose();
    });

    test('sendNoWait throws before start', () {
      final shell = PersistentShell(_FakeSSHClient());
      expect(
        () => shell.sendNoWait('C-c'),
        throwsA(isA<TmuxTransportException>()),
      );
    });

    test('dispose closes session', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();
      await shell.dispose();
      expect(client._session.closed, isTrue);
      expect(shell.isStarted, isFalse);
    });

    test('restart disposes and starts again', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();
      await shell.restart();
      expect(shell.isStarted, isTrue);
      await shell.dispose();
    });

    test('sendNoWait throws TmuxTransportException when not started', () {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      expect(
        () => shell.sendNoWait('hello'),
        throwsA(isA<TmuxTransportException>()),
      );
    });

    test('sendNoWait throws TmuxTransportException when closed', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();
      await shell.dispose();
      expect(
        () => shell.sendNoWait('hello'),
        throwsA(isA<TmuxTransportException>()),
      );
    });
  });

  group('PersistentShell.execWithExitCode', () {
    test('execWithExitCode returns output and exit code', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();

      final resultFuture = shell.execWithExitCode('whoami');
      final command = String.fromCharCodes(client._session.written.last);
      final markerId = RegExp(
        r'START_([0-9a-f]{16})',
      ).firstMatch(command)!.group(1)!;
      // RC エコーがコマンド末尾に付与される（終了コード捕捉用）
      expect(
        command,
        contains("printf '\\x01###RC_$markerId###:%d\\n' \"\$__muxpod_rc\""),
      );

      client._session.emitStdout(
        '\x01###START_$markerId###\x01\nalice\r\n'
        '\x01###RC_$markerId###:0\x01\n'
        '\x01###END_$markerId###\x01\r\n',
      );

      final result = await resultFuture;
      expect(result.output, 'alice');
      expect(result.exitCode, 0);
      await shell.dispose();
    });

    test('execWithExitCode captures a non-zero exit code', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();

      final resultFuture = shell.execWithExitCode('exit 3');
      final command = String.fromCharCodes(client._session.written.last);
      final markerId = RegExp(
        r'START_([0-9a-f]{16})',
      ).firstMatch(command)!.group(1)!;

      client._session.emitStdout(
        '\x01###START_$markerId###\x01\n'
        '\x01###RC_$markerId###:3\x01\n'
        '\x01###END_$markerId###\x01\n',
      );

      final result = await resultFuture;
      expect(result.output, '');
      expect(result.exitCode, 3);
      await shell.dispose();
    });

    test('exec (RC エコーなし) は exitCode を返さない', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();

      final resultFuture = shell.exec('whoami');
      final command = String.fromCharCodes(client._session.written.last);
      final markerId = RegExp(
        r'START_([0-9a-f]{16})',
      ).firstMatch(command)!.group(1)!;
      // exec は RC エコーを付与しない（tmux 既存利用者に影響させない）
      expect(
        command,
        isNot(contains("printf '\\x01###RC_$markerId###:%d\\n'")),
      );

      client._session.emitStdout(
        '\x01###START_$markerId###\x01\nalice\r\n'
        '\x01###END_$markerId###\x01\r\n',
      );

      expect(await resultFuture, 'alice');
      await shell.dispose();
    });

    test('execWithExitCode throws before start', () async {
      final shell = PersistentShell(_FakeSSHClient());
      await expectLater(
        shell.execWithExitCode('whoami'),
        throwsA(isA<PersistentShellError>()),
      );
    });
  });

  group('PersistentShell timeout safety', () {
    test(
      'timeout poisons the shell and no stale frame leaks to next command',
      () async {
        final client = _FakeSSHClient();
        final shell = PersistentShell(client);
        await shell.start();
        final firstSession = client._session;

        // 第1コマンド: 応答が返らず timeout する。
        await expectLater(
          shell.exec('slow-command', timeout: const Duration(milliseconds: 50)),
          throwsA(isA<PersistentShellError>()),
        );

        // timeout 後は shell が破棄され、旧 session は閉じられる。
        expect(
          shell.isStarted,
          isFalse,
          reason: 'timeout 後は shell が破棄されること（stale frame 混入防止）',
        );
        expect(
          firstSession.closed,
          isTrue,
          reason: '旧 session は閉じられ、遅延フレームを読まないこと',
        );

        // 再起動すると新しい session になる。
        await shell.start();
        expect(client.shellCalls, 2);
        expect(shell.isStarted, isTrue);

        // 新 session でコマンドが正常に実行できる。
        final resultFuture = shell.exec('whoami');
        final command = String.fromCharCodes(client._session.written.last);
        final markerId = RegExp(
          r'START_([0-9a-f]{16})',
        ).firstMatch(command)!.group(1)!;
        client._session.emitStdout(
          '\x01###START_$markerId###\x01\nalice\r\n'
          '\x01###END_$markerId###\x01\r\n',
        );
        expect(await resultFuture, 'alice');
        await shell.dispose();
      },
    );

    test('timeout command is not auto-retried', () async {
      final client = _FakeSSHClient();
      final shell = PersistentShell(client);
      await shell.start();

      final beforeTimeout = client._session.written.length;
      await expectLater(
        shell.exec('slow-command', timeout: const Duration(milliseconds: 50)),
        throwsA(isA<PersistentShellError>()),
      );

      // timeout したコマンドは shell 側で自動再実行されない。
      // （旧 session は閉じられ、新 session には初期化以外は書かれていない）
      await shell.start();
      final newSession = client._session;
      final newWrites = newSession.written.where(
        (w) =>
            !String.fromCharCodes(w).contains('HISTFILE=/dev/null') &&
            String.fromCharCodes(w) != 'exec bash --norc\n',
      );
      expect(newWrites, isEmpty, reason: 'timeout コマンドの自動再実行が無いこと');
      expect(beforeTimeout, greaterThanOrEqualTo(0));
      await shell.dispose();
    });
  });
}
