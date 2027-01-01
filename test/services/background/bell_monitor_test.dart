import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import '../../helpers/fake_ssh_client.dart';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/services/background/bell_monitor.dart';
import 'package:flutter_muxpod/services/background/power_policy.dart';
import 'package:flutter_muxpod/services/connection_error.dart';
import 'package:flutter_muxpod/services/ssh/ssh_authentication_error.dart';
import 'package:flutter_muxpod/services/tmux/bell.dart';

class _Transport extends FakeSshClient {
  late final output = StreamController<Uint8List>(
    onCancel: () async => closed = true,
  );
  bool closed = false;
  bool disposed = false;
  int probes = 0;
  @override
  Stream<Uint8List> watchCommand(String command) {
    output.add(Uint8List.fromList('ready\n'.codeUnits));
    return output.stream;
  }

  @override
  Future<bool> probeTransport() async {
    probes++;
    return false;
  }

  @override
  Future<void> dispose() async {
    disposed = true;
    await super.dispose();
  }
}

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  testWidgets('pending dedicated dial does not delay a terminal handover', (
    tester,
  ) async {
    final dial = Completer<_Transport>();
    final terminal = _Transport();
    final lateClient = _Transport();
    final monitor = BellMonitor.ssh(
      connect: () => dial.future,
      onStatus: (_) {},
      onBell: (_) {},
    )..setOnline(true);
    await tester.pump();
    monitor.setTerminal(terminal);
    await tester.pump();
    expect(terminal.output.hasListener, true);
    dial.complete(lateClient);
    await tester.pump();
    expect(lateClient.disposed, true);
    expect(lateClient.output.hasListener, false);
    await monitor.stop();
    expect(terminal.disposed, false);
    expect(terminal.closed, true);
  });
  testWidgets('borrow only a channel, then resume dedicated monitoring', (
    tester,
  ) async {
    final owned = <_Transport>[];
    final terminal = _Transport();
    final monitor = BellMonitor.ssh(
      connect: () async {
        final client = _Transport();
        owned.add(client);
        return client;
      },
      onStatus: (_) {},
      onBell: (_) {},
    );
    monitor.setOnline(true);
    await tester.pump();
    expect(owned.single.output.hasListener, true);
    monitor.setTerminal(terminal);
    await tester.pump();
    expect(owned.single.output.hasListener, false);
    expect(owned.single.closed, true);
    expect(owned.single.disposed, true);
    expect(terminal.output.hasListener, true);
    monitor.setTerminal(terminal);
    await tester.pump(const Duration(minutes: 5));
    expect(terminal.probes, 0);
    expect(terminal.output.hasListener, true);
    monitor.setTerminal(null);
    await tester.pump();
    expect(terminal.output.hasListener, false);
    expect(terminal.disposed, false);
    expect(owned.last.output.hasListener, true);
    await monitor.stop();
    expect(owned.last.disposed, true);
  });

  testWidgets('silent shared socket fails over without closing terminal', (
    tester,
  ) async {
    final terminal = _Transport()..setMaintenanceEnabled(false);
    final backup = _Transport();
    final monitor =
        BellMonitor.ssh(
            connect: () async => backup,
            onStatus: (_) {},
            onBell: (_) {},
          )
          ..setTerminal(terminal)
          ..setOnline(true);
    await tester.pump();
    await tester.pump(const Duration(minutes: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(terminal.probes, 1);
    expect(terminal.disposed, false);
    expect(terminal.output.hasListener, false);
    expect(backup.output.hasListener, true);
    await monitor.stop();
  });
  testWidgets('handover replaces a silent connection once, after close', (
    tester,
  ) async {
    final closing = Completer<void>();
    var starts = 0;
    final monitor = BellMonitor(
      open: (_) {
        starts++;
        return StreamController<BellEvent>(
          onCancel: () => closing.future,
        ).stream;
      },
      onStatus: (_) {},
      onBell: (_) {},
    );
    monitor.setOnline(true, kind: NetworkKind.wifi);
    await tester.pump();
    monitor.setOnline(true, kind: NetworkKind.mobile);
    monitor.setOnline(true, kind: NetworkKind.mobile);
    await tester.pump();
    expect(starts, 1);
    closing.complete();
    await tester.pump();
    expect(starts, 2);
    await monitor.stop();
  });

  testWidgets(
    'bell postpones idle probe; stale socket retries and stop cancels probe',
    (tester) async {
      var probes = 0;
      var closes = 0;
      var starts = 0;
      late StreamController<BellEvent> events;
      final monitor = BellMonitor(
        open: (ready) {
          starts++;
          events = StreamController<BellEvent>(
            onCancel: () async {
              closes++;
            },
          );
          ready(() async {
            probes++;
            return false;
          });
          return events.stream;
        },
        onStatus: (_) {},
        onBell: (_) {},
      );
      monitor.setOnline(true);
      await tester.pump();
      await tester.pump(const Duration(minutes: 4));
      events.add(
        const BellEvent(
          sessionId: r'$1',
          windowId: '@2',
          sessionName: 'work',
          windowName: 'omp',
          windowIndex: 1,
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(minutes: 4));
      expect(probes, 0);
      await tester.pump(const Duration(minutes: 1));
      expect(probes, 1);
      expect(closes, 1);
      await tester.pump(const Duration(seconds: 5));
      expect(starts, 2);
      await monitor.stop();
      await tester.pump(const Duration(minutes: 6));
      expect(closes, 2);
      expect(probes, 1);
    },
  );
  test('lookup disconnect retries instead of permanently stopping', () async {
    final statuses = <BellStatus>[];
    final monitor = BellMonitor(
      open: (_) => Stream.error(SshConnectionError('Not connected')),
      onStatus: statuses.add,
      onBell: (_) {},
    );
    monitor.setOnline(true);
    await _flush();
    expect(statuses.last, BellStatus.retrying);
    await monitor.stop();
  });
  test(
    'offline cancels retry; network return opens one stream and stop closes it',
    () async {
      var starts = 0;
      var stops = 0;
      final statuses = <BellStatus>[];
      final monitor = BellMonitor(
        open: (_) {
          starts++;
          if (starts == 1) throw const SocketException('offline');
          return StreamController<BellEvent>(
            onCancel: () {
              stops++;
            },
          ).stream;
        },
        onStatus: statuses.add,
        onBell: (_) {},
      );
      monitor.setOnline(true);
      await _flush();
      expect(statuses.last, BellStatus.retrying);
      monitor.setOnline(false);
      expect(statuses.last, BellStatus.offline);
      monitor.setOnline(true);
      monitor.setOnline(true);
      await _flush();
      expect(starts, 2);
      await monitor.stop();
      expect(stops, 1);
    },
  );

  test(
    'idle disconnect backs off and stop cancels the scheduled retry',
    () async {
      final delays = <int>[];
      late Timer retry;
      late void Function() fire;
      final monitor = BellMonitor(
        open: (_) => const Stream.empty(),
        onStatus: (_) {},
        onBell: (_) {},
      );
      await runZoned(
        () async {
          monitor.setOnline(true);
          await _flush();
          expect(delays, [5]);
          retry.cancel();
          fire();
          await _flush();
          expect(delays, [5, 10]);
          for (var i = 0; i < 9; i++) {
            retry.cancel();
            fire();
            await _flush();
          }
          expect(delays, [5, 10, 20, 40, 80, 160, 320, 640, 1280, 1800, 1800]);
          await monitor.stop();
          expect(retry.isActive, isFalse);
        },
        zoneSpecification: ZoneSpecification(
          createTimer: (self, parent, zone, duration, callback) {
            final timer = parent.createTimer(zone, duration, callback);
            if (duration.inSeconds > 0) {
              delays.add(duration.inSeconds);
              retry = timer;
              fire = callback;
            }
            return timer;
          },
        ),
      );
    },
  );

  test('authentication failure never loops on a network change', () async {
    var starts = 0;
    final statuses = <BellStatus>[];
    final monitor = BellMonitor(
      open: (_) {
        starts++;
        return Stream.error(SshAuthenticationError('denied'));
      },
      onStatus: statuses.add,
      onBell: (_) {},
    );
    monitor.setOnline(true);
    await _flush();
    expect(statuses.last, BellStatus.failed);
    monitor.setOnline(false);
    monitor.setOnline(true);
    await _flush();
    expect(starts, 1);
    await monitor.stop();
  });
}
