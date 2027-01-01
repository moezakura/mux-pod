import 'package:flutter/foundation.dart';
import 'package:flutter_muxpod/screens/terminal/herdr/herdr_types.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_pane.dart';
import 'package:flutter_test/flutter_test.dart';

MultiplexerPane _pane(
  String id, {
  int left = 0,
  int top = 0,
  int width = 80,
  int height = 24,
}) {
  return MultiplexerPane(
    index: 0,
    id: id,
    left: left,
    top: top,
    width: width,
    height: height,
  );
}

HerdrPaneIndicatorData _data({
  String? activePaneId = 'w1:p1',
  int secondLeft = 80,
  int secondWidth = 80,
}) {
  return HerdrPaneIndicatorData(
    activePaneId: activePaneId,
    panes: [
      _pane('w1:p1'),
      _pane('w1:p2', left: secondLeft, width: secondWidth),
    ],
  );
}

void main() {
  group('HerdrPaneIndicatorData', () {
    test('is equal for freshly allocated identical panes and active pane', () {
      final a = _data();
      final b = _data();
      expect(identical(a, b), isFalse);
      expect(identical(a.panes, b.panes), isFalse);
      expect(a, b);
      expect(a.hashCode, b.hashCode);
    });

    test('differs when the active pane changes', () {
      expect(_data(activePaneId: 'w1:p1'), isNot(_data(activePaneId: 'w1:p2')));
      expect(_data(activePaneId: 'w1:p1'), isNot(_data(activePaneId: null)));
    });

    test('differs when any pane geometry field changes', () {
      final base = _data();
      expect(base, isNot(_data(secondLeft: 81)));
      expect(
        base,
        isNot(
          HerdrPaneIndicatorData(
            activePaneId: 'w1:p1',
            panes: [_pane('w1:p1', top: 1), _pane('w1:p2', left: 80)],
          ),
        ),
      );
      expect(
        base,
        isNot(
          HerdrPaneIndicatorData(
            activePaneId: 'w1:p1',
            panes: [_pane('w1:p1', height: 25), _pane('w1:p2', left: 80)],
          ),
        ),
      );
      expect(base, isNot(_data(secondWidth: 81)));
    });

    test('differs when pane ids, order, or count change', () {
      final base = _data();
      expect(
        base,
        isNot(
          HerdrPaneIndicatorData(
            activePaneId: 'w1:p1',
            panes: [_pane('w1:p1'), _pane('w1:p3', left: 80)],
          ),
        ),
      );
      expect(
        base,
        isNot(
          HerdrPaneIndicatorData(
            activePaneId: 'w1:p1',
            panes: [_pane('w1:p2', left: 80), _pane('w1:p1')],
          ),
        ),
      );
      expect(
        base,
        isNot(
          HerdrPaneIndicatorData(
            activePaneId: 'w1:p1',
            panes: [_pane('w1:p1'), _pane('w1:p2', left: 80), _pane('w1:p3')],
          ),
        ),
      );
    });

    test('ValueNotifier suppresses duplicate identical notifications', () {
      final notifier = ValueNotifier<HerdrPaneIndicatorData?>(null);
      addTearDown(notifier.dispose);
      var notifications = 0;
      notifier.addListener(() => notifications++);

      notifier.value = _data();
      notifier.value = _data();
      expect(notifications, 1);

      notifier.value = _data(activePaneId: 'w1:p2');
      expect(notifications, 2);

      notifier.value = _data(activePaneId: 'w1:p2');
      expect(notifications, 2);

      notifier.value = _data(activePaneId: 'w1:p2', secondLeft: 90);
      expect(notifications, 3);
    });
  });
}
