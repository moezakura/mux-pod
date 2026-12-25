import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/services/background/bell_monitor.dart';
import 'package:flutter_muxpod/services/connection_error.dart';
import 'package:flutter_muxpod/services/ssh/ssh_authentication_error.dart';
import 'package:flutter_muxpod/services/tmux/bell.dart';

Future<void> _flush() => Future<void>.delayed(Duration.zero);

void main() {
  test('lookup disconnect retries instead of permanently stopping', () async {
    final statuses = <BellStatus>[];
    final monitor = BellMonitor(
      open: () => Stream.error(SshConnectionError('Not connected')),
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
        open: () {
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
        open: () => const Stream.empty(),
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
      open: () {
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
