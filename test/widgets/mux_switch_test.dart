import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_switch.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop(bool _) {}

Widget _wrap(Widget child, {MuxTokens tokens = MuxTokens.dark}) => MaterialApp(
  theme: ThemeData(extensions: [tokens]),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  testWidgets(
    'off track uses fill3 with l1 border and on track uses accentFill in both themes',
    (tester) async {
      for (final tokens in [MuxTokens.light, MuxTokens.dark]) {
        await tester.pumpWidget(
          _wrap(MuxSwitch(value: false, onChanged: _noop), tokens: tokens),
        );
        await tester.pumpAndSettle();
        final offTrack = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final off = offTrack.decoration! as BoxDecoration;
        expect(off.color, tokens.fill3);
        final border =
            (offTrack.foregroundDecoration! as BoxDecoration).border! as Border;
        expect(border.top.color, tokens.l1);
        expect(border.top.width, 1);

        await tester.pumpWidget(
          _wrap(MuxSwitch(value: true, onChanged: _noop), tokens: tokens),
        );
        await tester.pumpAndSettle();
        final onTrack = tester.widget<AnimatedContainer>(
          find.byType(AnimatedContainer),
        );
        final on = onTrack.decoration! as BoxDecoration;
        expect(on.color, tokens.accentFill);
        expect(onTrack.foregroundDecoration, isNull);
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('knob starts left when off and animates to the right when on', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(MuxSwitch(value: false, onChanged: _noop)));

    final off = tester.widget<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(off.left, 2);
    expect(off.top, 2);
    expect(off.width, 27);
    expect(off.height, 27);
    expect(off.duration, const Duration(milliseconds: 160));
    expect(off.curve, MuxMotion.out);
    final offX = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AnimatedPositioned),
            matching: find.byType(DecoratedBox),
          ),
        )
        .dx;

    await tester.pumpWidget(_wrap(MuxSwitch(value: true, onChanged: _noop)));

    final on = tester.widget<AnimatedPositioned>(
      find.byType(AnimatedPositioned),
    );
    expect(on.left, 22);
    expect(on.top, 2);
    expect(on.duration, const Duration(milliseconds: 160));

    await tester.pumpAndSettle();
    final onX = tester
        .getTopLeft(
          find.descendant(
            of: find.byType(AnimatedPositioned),
            matching: find.byType(DecoratedBox),
          ),
        )
        .dx;
    expect(onX - offX, closeTo(20, 0.001));
  });

  testWidgets('has a touch target of at least 48x44 that accepts taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(MuxSwitch(value: false, onChanged: (_) => taps++)),
    );

    final size = tester.getSize(find.byType(MuxSwitch));
    expect(size.width, greaterThanOrEqualTo(48));
    expect(size.height, greaterThanOrEqualTo(44));

    final topLeft = tester.getTopLeft(find.byType(MuxSwitch));
    await tester.tapAt(topLeft + const Offset(2, 2));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('tap requests the opposite value for both states', (
    tester,
  ) async {
    final values = <bool>[];
    await tester.pumpWidget(
      _wrap(MuxSwitch(value: false, onChanged: values.add)),
    );
    await tester.tap(find.byType(MuxSwitch));
    await tester.pump();

    await tester.pumpWidget(
      _wrap(MuxSwitch(value: true, onChanged: values.add)),
    );
    await tester.tap(find.byType(MuxSwitch));
    await tester.pump();

    expect(values, [true, false]);
  });

  testWidgets('disabled switch ignores taps and reports disabled semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          MuxSwitch(
            value: false,
            enabled: false,
            semanticLabel: 'Wi-Fi',
            onChanged: (_) => taps++,
          ),
        ),
      );

      await tester.tap(find.byType(MuxSwitch));
      await tester.pump();

      expect(taps, 0);
      expect(find.byType(Opacity), findsOneWidget);
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.4);
      expect(
        tester.getSemantics(find.byType(MuxSwitch)),
        isSemantics(
          label: 'Wi-Fi',
          hasToggledState: true,
          isToggled: false,
          isEnabled: false,
          hasTapAction: false,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('enabled switch exposes label, toggled state and tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(MuxSwitch(value: true, semanticLabel: 'Wi-Fi', onChanged: _noop)),
      );
      expect(
        tester.getSemantics(find.byType(MuxSwitch)),
        isSemantics(
          label: 'Wi-Fi',
          hasToggledState: true,
          isToggled: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.pumpWidget(
        _wrap(
          MuxSwitch(value: false, semanticLabel: 'Wi-Fi', onChanged: _noop),
        ),
      );
      expect(
        tester.getSemantics(find.byType(MuxSwitch)),
        isSemantics(
          label: 'Wi-Fi',
          hasToggledState: true,
          isToggled: false,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });
}
