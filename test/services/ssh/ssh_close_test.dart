import 'dart:async';

import 'package:dartssh2/dartssh2.dart';
// ignore: implementation_imports
import 'package:dartssh2/src/ssh_channel.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/services/ssh/ssh_close.dart';

class _FakeChannel implements SSHChannel {
  @override
  Future<void> close() =>
      Future<void>.error(SSHStateError('Transport is closed'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSession implements SSHSession {
  @override
  SSHChannel get channel => _FakeChannel();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSftp implements SftpClient {
  @override
  Future<void> close() =>
      Future<void>.error(SSHStateError('Transport is closed'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSocket implements SSHSocket {
  @override
  Future<void> close() =>
      Future<void>.error(SSHStateError('Transport is closed'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test(
    'SSH close helpers swallow async close errors from closed transports',
    () async {
      final uncaught = <Object>[];
      await runZonedGuarded(
        () async {
          closeSessionQuietly(_FakeSession());
          closeSftpQuietly(_FakeSftp());
          closeSocketQuietly(_FakeSocket());
          await Future<void>.delayed(const Duration(milliseconds: 50));
        },
        (error, stackTrace) {
          uncaught.add(error);
        },
      );
      expect(uncaught, isEmpty);
    },
  );
}
