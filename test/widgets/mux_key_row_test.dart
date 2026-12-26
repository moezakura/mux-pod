import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_key_row.dart';

import 'helpers/special_keys_bar_harness.dart';

void main() {
  group('MuxKeyRow and cap styling', () {
    testWidgets('caps rest on fill2, press fill3 immediately and fade back', (
      tester,
    ) async {
      final taps = <String>[];
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: Brightness.dark),
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: 300,
                child: MuxKeyRow(
                  children: [MuxKeyCap(label: 'K', onTap: () => taps.add('k'))],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      const tokens = MuxTokens.dark;
      expect(tester.getSize(find.byType(MuxKeyRow)).height, 48);
      final cap = find.byType(MuxKeyCap);
      final capSize = tester.getSize(cap);
      expect(capSize.height, 40);
      expect(capSize.width, greaterThanOrEqualTo(44));

      final animated = find.descendant(
        of: cap,
        matching: find.byType(AnimatedContainer),
      );
      BoxDecoration decoration() =>
          tester.widget<AnimatedContainer>(animated).decoration!
              as BoxDecoration;

      expect(decoration().color, tokens.fill2);
      expect(
        (decoration().borderRadius! as BorderRadius).topLeft.x,
        MuxRadii.rCtl,
      );
      final label = tester.widget<Text>(find.text('K'));
      expect(label.style!.fontSize, 13);
      expect(label.style!.height, closeTo(16 / 13, 0.001));
      expect(label.style!.fontWeight, FontWeight.w500);
      expect(label.style!.color, tokens.t1);
      expect(
        find.descendant(of: cap, matching: find.byType(ScaleTransition)),
        findsNothing,
      );

      final gesture = await tester.startGesture(tester.getCenter(cap));
      await tester.pump();
      expect(decoration().color, tokens.fill3);
      expect(
        tester.widget<AnimatedContainer>(animated).duration,
        Duration.zero,
      );

      await gesture.up();
      await tester.pump();
      expect(
        tester.widget<AnimatedContainer>(animated).duration,
        MuxMotion.pressFade,
      );
      expect(taps, ['k']);
      await tester.pump(const Duration(milliseconds: 300));
      expect(decoration().color, tokens.fill2);
    });

    testWidgets('rows scroll horizontally without a scrollbar', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              width: 200,
              child: MuxKeyRow(
                children: [
                  for (var i = 0; i < 10; i++)
                    MuxKeyCap(label: 'K$i', onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(horizontalScroller(), findsOneWidget);
      expect(find.byType(Scrollbar), findsNothing);
      expect(tester.takeException(), isNull);
    });
  });

  group('SpecialKeysBar ctrl latch and chords', () {
    testWidgets('ctrl latches, cross-fades to chords and sends the chord', (
      tester,
    ) async {
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();

      expect(find.byType(AnimatedSwitcher), findsWidgets);
      for (final label in [
        '^C stop',
        '^D eof',
        '^R search',
        '^L clear',
        '^Z suspend',
        '^A start',
        '^E end',
      ]) {
        expect(find.text(label), findsOneWidget);
      }
      expect(find.text('ESC'), findsNothing);
      expect(find.text('TAB'), findsNothing);
      expect(find.text('SHIFT'), findsNothing);
      expect(find.text('CTRL'), findsOneWidget);
      expect(find.text('PgUp'), findsOneWidget);

      await tester.tap(find.text('^C stop'));
      await tester.pumpAndSettle();

      expect(specials, ['C-c']);
      expect(find.text('^C stop'), findsNothing);
      expect(find.text('ESC'), findsOneWidget);
    });

    testWidgets('every named chord maps to its tmux control key', (
      tester,
    ) async {
      const expected = {
        '^C stop': 'C-c',
        '^D eof': 'C-d',
        '^R search': 'C-r',
        '^L clear': 'C-l',
        '^Z suspend': 'C-z',
        '^A start': 'C-a',
        '^E end': 'C-e',
      };
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      for (final entry in expected.entries) {
        await tester.tap(find.text('CTRL'));
        await tester.pumpAndSettle();
        await tester.tap(find.text(entry.key));
        await tester.pumpAndSettle();
        expect(specials.last, entry.value);
      }
      expect(specials, expected.values.toList());
    });

    testWidgets('double-tap locks ctrl until ctrl is tapped again', (
      tester,
    ) async {
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text('^R search'), findsOneWidget);

      await tester.tap(find.text('^R search'));
      await tester.pumpAndSettle();
      expect(specials, ['C-r']);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
      expect(find.text('^R search'), findsOneWidget);

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.lock_outline), findsNothing);
      expect(find.text('^R search'), findsNothing);
      expect(find.text('ESC'), findsOneWidget);
    });

    testWidgets('custom keys stay visible in the chord layer', (tester) async {
      final keys = <String>[];
      final specials = <String>[];
      final a = ck('ck_1_a', 'A');
      await tester.pumpWidget(
        customHarness(
          customButtons: [a],
          row0Tokens: [ckToken(a.id)],
          onKeyPressed: keys.add,
          onSpecialKeyPressed: specials.add,
        ),
      );
      await tester.pump();

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      expect(find.text('A'), findsOneWidget);
      expect(find.text('^C stop'), findsOneWidget);

      await tester.tap(find.text('A'));
      await tester.pumpAndSettle();
      expect(keys, ['x']);
      expect(specials, isEmpty);
      expect(find.text('^C stop'), findsNothing);
    });

    testWidgets('custom key before ctrl keeps its place in both layers', (
      tester,
    ) async {
      final a = ck('ck_1_a', 'A');
      await tester.pumpWidget(
        customHarness(
          customButtons: [a],
          row1Tokens: ['esc', ckToken(a.id), 'ctrl', 'alt', 'slash'],
        ),
      );
      await tester.pump();

      final ctrlX = tester.getTopLeft(find.text('CTRL')).dx;
      expect(tester.getTopLeft(find.text('A')).dx, lessThan(ctrlX));
      expect(tester.getTopLeft(find.text('/')).dx, greaterThan(ctrlX));

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();

      final latchedCtrlX = tester.getTopLeft(find.text('CTRL')).dx;
      expect(find.text('A'), findsOneWidget);
      expect(find.text('^C stop'), findsOneWidget);
      expect(tester.getTopLeft(find.text('A')).dx, lessThan(latchedCtrlX));
      expect(
        tester.getTopLeft(find.text('^C stop')).dx,
        greaterThan(latchedCtrlX),
      );
    });
  });

  group('SpecialKeysBar modifier latches and gestures', () {
    testWidgets('alt is a one-shot latch consumed by the next key', (
      tester,
    ) async {
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      await tester.tap(find.text('ALT'));
      await tester.pump();
      await tester.tap(find.text('ESC'));
      await tester.pump();
      expect(specials, ['M-Escape']);

      await tester.tap(find.text('ESC'));
      await tester.pump();
      expect(specials, ['M-Escape', 'Escape']);
    });

    testWidgets('arrow caps send Home/PgDn/PgUp/End on swipe up', (
      tester,
    ) async {
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_left),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_down),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_up),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_right),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();

      expect(specials, ['Home', 'NPage', 'PPage', 'End']);
    });

    testWidgets('arrow swipe up keeps active alt or locked ctrl modifier', (
      tester,
    ) async {
      final specials = <String>[];
      await tester.pumpWidget(customHarness(onSpecialKeyPressed: specials.add));
      await tester.pump();

      await tester.tap(find.text('ALT'));
      await tester.pump();
      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_up),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      expect(specials, ['M-PPage']);

      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      await tester.drag(
        find.byIcon(Icons.keyboard_arrow_up),
        const Offset(0, -40),
      );
      await tester.pumpAndSettle();
      expect(specials.last, 'C-PPage');
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    });

    testWidgets('holding the up arrow for 400ms opens history', (tester) async {
      var history = 0;
      final specials = <String>[];
      await tester.pumpWidget(
        customHarness(
          onHistory: () => history++,
          onSpecialKeyPressed: specials.add,
        ),
      );
      await tester.pump();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.keyboard_arrow_up)),
      );
      await tester.pump(const Duration(milliseconds: 420));
      expect(history, 1);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(specials, isEmpty);

      await tester.tap(find.byIcon(Icons.keyboard_arrow_up));
      await tester.pump();
      expect(specials, ['Up']);
    });

    testWidgets('horizontal drag cancels the up-arrow hold', (tester) async {
      var history = 0;
      final specials = <String>[];
      await tester.pumpWidget(
        customHarness(
          onHistory: () => history++,
          onSpecialKeyPressed: specials.add,
        ),
      );
      await tester.pump();

      final gesture = await tester.startGesture(
        tester.getCenter(find.byIcon(Icons.keyboard_arrow_up)),
      );
      await gesture.moveBy(const Offset(30, 0));
      await tester.pump(const Duration(milliseconds: 420));
      expect(history, 0);

      await gesture.up();
      await tester.pumpAndSettle();
      expect(specials, isEmpty);
    });

    testWidgets('tapping caps does not steal focus from direct input', (
      tester,
    ) async {
      await tester.pumpWidget(customHarness(directInput: true));
      await tester.pump();

      final field = tester.widget<TextField>(directInputField());
      field.focusNode!.requestFocus();
      await tester.pump();
      expect(field.focusNode!.hasFocus, isTrue);

      await tester.tap(find.text('ESC'));
      await tester.pump();
      await tester.tap(find.text('CTRL'));
      await tester.pumpAndSettle();
      expect(field.focusNode!.hasFocus, isTrue);
    });
  });
}
