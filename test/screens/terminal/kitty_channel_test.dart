import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/kitty_channel.dart';
import 'package:flutter_muxpod/services/tmux/kitty_stream.dart';
import '../../helpers/fake_ssh_client.dart';

class _Client extends FakeSshClient {
  final streams = <StreamController<Uint8List>>[];

  @override
  Stream<Uint8List> watchTmuxOutput(String session) {
    final stream = StreamController<Uint8List>();
    streams.add(stream);
    return stream.stream;
  }
}

void main() {
  testWidgets(
    'fragmented records wake only the selected pane and EOF restores polling',
    (tester) async {
      final client = _Client();
      final events = <TmuxControlEvent>[];
      Future<void> show(String pane) => tester.pumpWidget(
        KittyChannel(
          client: client,
          session: 'work',
          pane: pane,
          onControlEvent: events.add,
          child: const SizedBox(),
        ),
      );
      await show('%1');
      final stream = client.streams.single;
      void send(String s) => stream.add(Uint8List.fromList(s.codeUnits));
      send('%begin 1 2 0\n%session-cha');
      send('nged \$0 work\n%output %10 other\n%out');
      send('put %1 x\n%window-renamed @1 test\n');
      await tester.pump();
      expect(events, [
        TmuxControlEvent.attached,
        TmuxControlEvent.output,
        TmuxControlEvent.tree,
      ]);
      await show('%2');
      events.clear();
      send('%output %1 other\n%output %2 active\n');
      await stream.close();
      await tester.pump();
      expect(events, [TmuxControlEvent.output, TmuxControlEvent.closed]);
    },
  );
  testWidgets(
    'graphics channel follows owner and suspension, EOF leaves terminal usable',
    (tester) async {
      final first = _Client();
      final next = _Client();
      var taps = 0;
      Future<void> show(_Client? client, String session, String pane) =>
          tester.pumpWidget(
            KittyChannel(
              client: client,
              session: session,
              pane: pane,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => taps++,
              ),
            ),
          );
      await show(first, 'work', '%1');
      final old = first.streams.single;
      expect(old.hasListener, isTrue);
      await show(first, 'work', '%2');
      expect(old.hasListener, isTrue);
      await show(first, 'new', '%3');
      expect(old.hasListener, isFalse);
      await show(next, 'new', '%3');
      expect(first.streams.last.hasListener, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(next.streams.single.hasListener, isFalse);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      final live = next.streams.last;
      expect(live.hasListener, isTrue);
      live.addError(StateError('control mode unavailable'));
      await live.close();
      await tester.pump();
      await tester.tap(find.byType(GestureDetector));
      expect(taps, 1);
      expect(next.isConnected, isTrue);
      await show(null, 'new', '%3');
      await show(next, 'new', '%3');
      await tester.pumpWidget(const SizedBox());
      expect(next.streams.last.hasListener, isFalse);
    },
  );
}
