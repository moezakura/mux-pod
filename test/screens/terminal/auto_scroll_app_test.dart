import 'package:flutter/material.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_text_view.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late List<int> ticks;
  late List<double> overscrolls;

  Future<void> pump(
    WidgetTester tester, {
    required bool autoScroll,
    int lines = 5,
    TerminalMode mode = TerminalMode.normal,
  }) async {
    SharedPreferences.setMockInitialValues({});
    ticks = [];
    overscrolls = [];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: Scaffold(
            body: NotificationListener<OverscrollNotification>(
              // Stands for the screen's handler that loads tmux history.
              onNotification: (n) {
                if (n.metrics.axis == Axis.vertical) {
                  overscrolls.add(n.overscroll);
                }
                return false;
              },
              child: AnsiTextView(
                text: List.generate(lines, (i) => 'line $i').join('\n'),
                paneWidth: 40,
                paneHeight: lines,
                mode: mode,
                autoScrollApp: autoScroll,
                onAutoScrollTicks: ticks.add,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> swipe(WidgetTester tester, double dy) async {
    await tester.timedDrag(
      find.byType(ListView),
      Offset(0, dy),
      const Duration(milliseconds: 400),
    );
    await tester.pumpAndSettle();
  }

  int total() => ticks.fold(0, (a, b) => a + b);

  testWidgets('swipes on a screen that fits go to the app', (tester) async {
    await pump(tester, autoScroll: true);

    await swipe(tester, 200);
    expect(total(), greaterThan(0), reason: 'finger down scrolls the app up');
    ticks.clear();

    await swipe(tester, -200);
    expect(total(), lessThan(0), reason: 'finger up scrolls the app down');
    expect(overscrolls, isEmpty, reason: 'history must not be loaded');
  });

  testWidgets('a tall screen scrolls locally before the app', (tester) async {
    await pump(tester, autoScroll: true, lines: 200);
    final position = tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position;
    position.jumpTo(position.maxScrollExtent);
    await tester.pump();

    await swipe(tester, 150);
    expect(position.pixels, lessThan(position.maxScrollExtent));
    expect(ticks, isEmpty);

    position.jumpTo(0);
    await tester.pump();
    await swipe(tester, 150);
    expect(total(), greaterThan(0));
  });

  testWidgets('nothing is sent without a full-screen app', (tester) async {
    await pump(tester, autoScroll: false, lines: 200);
    tester
        .state<ScrollableState>(find.byType(Scrollable).last)
        .position
        .jumpTo(0);
    await tester.pump();

    await swipe(tester, 200);

    expect(ticks, isEmpty);
    expect(overscrolls, isNotEmpty);
  });

  testWidgets('select mode keeps swipes local', (tester) async {
    await pump(tester, autoScroll: true, mode: TerminalMode.select);

    await swipe(tester, 200);

    expect(ticks, isEmpty);
  });
}
