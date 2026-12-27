import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_muxpod/screens/terminal/widgets/ansi_text_view.dart';

import '../../helpers/fake_ssh_client.dart';
import '../../helpers/terminal_test_scaffold.dart';
import 'helpers/scroll_send_test_helpers.dart';

final _scrollButton = find.byIcon(Icons.keyboard_double_arrow_down);

/// Rows of the pane, more than the visible area can show.
const _paneRows = 300;

/// A pane with text in its first [textRows] rows and the cursor in the last
/// of them or in [cursorRow]. The rows below the text are empty. [history]
/// rows come before the pane.
String _pane(
  int textRows, {
  int history = 0,
  int? cursorRow,
  int paneRows = _paneRows,
}) =>
    '${List.generate(history, (i) => 'old-$i\n').join()}'
    '${List.generate(paneRows, (i) => i < textRows ? 'row-$i' : '').join('\n')}'
    '\n3,${cursorRow ?? textRows - 1},80,$paneRows\n';

Finder _verticalList() => find.descendant(
  of: find.byType(AnsiTextView),
  matching: find.byWidgetPredicate(
    (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
  ),
);

ScrollPosition _position(WidgetTester tester) =>
    tester.state<ScrollableState>(_verticalList()).position;

double _rowHeight(WidgetTester tester) => tester
    .widget<ListView>(
      find.descendant(
        of: find.byType(AnsiTextView),
        matching: find.byType(ListView),
      ),
    )
    .itemExtent!;

void _expectRowVisible(WidgetTester tester, int row) {
  final position = _position(tester);
  final rowHeight = _rowHeight(tester);
  expect(position.pixels, lessThanOrEqualTo(row * rowHeight));
  expect(
    position.pixels + position.viewportDimension,
    greaterThanOrEqualTo((row + 1) * rowHeight - 0.01),
  );
}

Future<FakeSshClient> _open(
  WidgetTester tester,
  int textRows, {
  int history = 0,
  int paneRows = _paneRows,
}) async {
  final client = await TerminalTestScaffold.pumpTerminalScreen(
    tester,
    settings: kFixedFontSettings,
    execOutputs: {
      'capture-pane': _pane(textRows, history: history, paneRows: paneRows),
    },
  );
  // The first scroll starts after 100 ms and takes 300 ms.
  await tester.pump(const Duration(milliseconds: 100));
  tester.binding.scheduleFrame();
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 400));
  return client;
}

/// Changes the pane and waits for the next poll and the follow after it.
Future<void> _output(
  WidgetTester tester,
  FakeSshClient client,
  int textRows, {
  int? cursorRow,
}) async {
  client.execOutputs = {
    ...client.execOutputs,
    'capture-pane': _pane(textRows, cursorRow: cursorRow),
  };
  await tester.pump(const Duration(milliseconds: 2500));
  await tester.pump();
  expect(
    tester.widget<AnsiTextView>(find.byType(AnsiTextView)).text,
    contains('row-${textRows - 1}'),
  );
}

Future<void> _setKeyboard(WidgetTester tester, double height) async {
  tester.view.viewInsets = FakeViewPadding(bottom: height);
  await tester.pump();
  await tester.pump();
}

void main() {
  group('TerminalScreen follow target in a pane higher than the view', () {
    testWidgets('new output keeps the text in the upper rows visible', (
      tester,
    ) async {
      final client = await _open(tester, 10);
      expect(_position(tester).maxScrollExtent, greaterThan(0));
      await _setKeyboard(tester, 800);

      await _output(tester, client, 12);

      expect(_position(tester).pixels, 0);
      _expectRowVisible(tester, 11);
    });

    testWidgets('the keyboard does not cover the cursor row', (tester) async {
      await _open(tester, 120);
      final closed = _position(tester).viewportDimension;
      _expectRowVisible(tester, 119);

      await _setKeyboard(tester, 800);
      expect(_position(tester).viewportDimension, lessThan(closed));
      _expectRowVisible(tester, 119);

      await _setKeyboard(tester, 0);
      expect(_position(tester).viewportDimension, closed);
      _expectRowVisible(tester, 119);
    });

    testWidgets('short text does not show the history above the pane', (
      tester,
    ) async {
      await _open(tester, 5, history: 50);
      final paneTop = 50 * _rowHeight(tester);
      expect(_position(tester).pixels, closeTo(paneTop, 0.01));

      await _setKeyboard(tester, 800);

      expect(_position(tester).pixels, closeTo(paneTop, 0.01));
    });

    testWidgets('the keyboard does not move a view in the history', (
      tester,
    ) async {
      await _open(tester, _paneRows);
      await tester.drag(_verticalList(), const Offset(0, 600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final pixels = _position(tester).pixels;
      expect(pixels, lessThan(_position(tester).maxScrollExtent - 50));

      await _setKeyboard(tester, 800);

      expect(_position(tester).pixels, closeTo(pixels, 0.01));
    });

    testWidgets('new output returns from the empty rows to the cursor', (
      tester,
    ) async {
      final client = await _open(tester, 10);
      await tester.drag(_verticalList(), const Offset(0, -600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(_position(tester).pixels, greaterThan(200));

      await _output(tester, client, 12);

      expect(_position(tester).pixels, 0);
    });

    testWidgets('the view follows a cursor move without new text', (
      tester,
    ) async {
      final client = await _open(tester, 120);
      await _setKeyboard(tester, 800);
      final before = _position(tester).pixels;

      await _output(tester, client, 120, cursorRow: 124);

      expect(_position(tester).pixels, greaterThan(before));
      _expectRowVisible(tester, 124);
    });

    testWidgets('the view follows again after the keyboard closed at the end', (
      tester,
    ) async {
      await _open(tester, _paneRows);
      await _setKeyboard(tester, 800);
      await tester.drag(_verticalList(), const Offset(0, 100));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final position = _position(tester);
      expect(position.pixels, lessThan(position.maxScrollExtent - 10));

      await _setKeyboard(tester, 0);
      await _setKeyboard(tester, 800);

      _expectRowVisible(tester, _paneRows - 1);
    });

    testWidgets('a drag wins against a follow that still runs', (tester) async {
      await _open(tester, _paneRows);
      // One frame only: the check after the jump waits for the next frame.
      tester.view.viewInsets = const FakeViewPadding(bottom: 800);
      await tester.pump();
      final end = _position(tester).maxScrollExtent;
      expect(_position(tester).pixels, closeTo(end, 1.0));

      final gesture = await tester.startGesture(
        tester.getCenter(_verticalList()),
      );
      await gesture.moveBy(const Offset(0, 50));
      await gesture.moveBy(const Offset(0, 200));
      final dragged = _position(tester).pixels;
      expect(dragged, lessThan(end - 100));
      await tester.pump();
      await tester.pump();

      expect(_position(tester).pixels, closeTo(dragged, 0.01));
      await gesture.up();
      await tester.pump(const Duration(milliseconds: 500));
    });

    testWidgets('the return to normal mode goes to the newest position', (
      tester,
    ) async {
      await _open(tester, 5, history: 50);
      final paneTop = 50 * _rowHeight(tester);

      await enterMode(tester, 'Scroll Send Mode');
      await enterMode(tester, 'Normal Mode');

      expect(mode(tester), TerminalMode.normal);
      expect(_position(tester).pixels, closeTo(paneTop, 0.01));
    });

    testWidgets('the scroll button is there after the open of a full pane', (
      tester,
    ) async {
      await _open(tester, _paneRows);

      final position = _position(tester);
      expect(position.pixels, closeTo(position.maxScrollExtent, 1.0));
      expect(_scrollButton, findsOneWidget);
    });

    testWidgets('the scroll button is there if the text ends in the view', (
      tester,
    ) async {
      await _open(tester, 80);

      // The newest position is the top of the list, but the list can scroll.
      expect(_position(tester).pixels, 0);
      expect(_position(tester).maxScrollExtent, greaterThan(0));
      expect(_scrollButton, findsOneWidget);
    });
  });

  testWidgets('a pane that fits in the view opens without the scroll button', (
    tester,
  ) async {
    await _open(tester, 24, paneRows: 24);

    expect(
      tester.widget<AnsiTextView>(find.byType(AnsiTextView)).text,
      contains('row-23'),
    );
    expect(_position(tester).maxScrollExtent, closeTo(0, 0.01));
    expect(_scrollButton, findsNothing);
  });
}
