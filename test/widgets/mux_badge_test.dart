import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_badge.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  home: Scaffold(body: Center(child: child)),
);

void main() {
  const tokens = MuxTokens.dark;

  test('tone colours map to the matching tokens', () {
    expect(tokens.toneHue(MuxTone.ok), tokens.ok);
    expect(tokens.toneHue(MuxTone.warn), tokens.warn);
    expect(tokens.toneHue(MuxTone.bad), tokens.bad);
    expect(tokens.toneHue(MuxTone.live), tokens.live);
    expect(tokens.toneHue(MuxTone.accent), tokens.accent);
    expect(tokens.toneHue(MuxTone.muted), tokens.t3);

    expect(tokens.toneInk(MuxTone.ok), tokens.okInk);
    expect(tokens.toneInk(MuxTone.warn), tokens.warnInk);
    expect(tokens.toneInk(MuxTone.bad), tokens.badInk);
    expect(tokens.toneInk(MuxTone.live), tokens.liveInk);
    expect(tokens.toneInk(MuxTone.accent), tokens.accentInk);
    expect(tokens.toneInk(MuxTone.muted), tokens.t2);

    expect(tokens.toneTint(MuxTone.ok), tokens.okTint);
    expect(tokens.toneTint(MuxTone.ok, strong: true), tokens.okTintStrong);
    expect(tokens.toneTint(MuxTone.muted), tokens.fill2);
    expect(tokens.toneTint(MuxTone.muted, strong: true), tokens.fill3);
  });

  testWidgets('MuxStatusDot renders a circular tone-coloured dot', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const MuxStatusDot(tone: MuxTone.live, size: 8)),
    );

    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(MuxStatusDot),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(decoration.color, tokens.toneHue(MuxTone.live));
    expect(container.constraints, BoxConstraints.tightFor(width: 8, height: 8));
  });

  testWidgets('MuxStatusDot defaults to 6px and exposes optional semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(const MuxStatusDot(tone: MuxTone.ok, semanticLabel: 'Online')),
      );

      expect(
        tester.getSemantics(find.byType(MuxStatusDot)),
        isSemantics(label: 'Online'),
      );

      await tester.pumpWidget(_wrap(const MuxStatusDot(tone: MuxTone.ok)));
      expect(
        find.descendant(
          of: find.byType(MuxStatusDot),
          matching: find.byType(Semantics),
        ),
        findsNothing,
      );
      final container = tester.widget<Container>(
        find.descendant(
          of: find.byType(MuxStatusDot),
          matching: find.byType(Container),
        ),
      );
      expect(
        container.constraints,
        BoxConstraints.tightFor(width: 6, height: 6),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('MuxBadge uses tone ink/tint, height 20 and chip radius', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(const MuxBadge(label: 'Live', tone: MuxTone.live)),
    );

    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(MuxBadge),
        matching: find.byType(Container),
      ),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, tokens.toneTint(MuxTone.live));
    expect(decoration.borderRadius, BorderRadius.circular(MuxRadii.rChip));
    expect(container.constraints?.maxHeight, 20);
    expect(container.constraints?.minHeight, 20);

    final text = tester.widget<Text>(find.text('Live'));
    expect(text.style!.color, tokens.toneInk(MuxTone.live));
  });

  testWidgets('MuxBadge renders optional icon in tone ink', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const MuxBadge(
          label: 'Error',
          tone: MuxTone.bad,
          icon: Icons.error_outline,
        ),
      ),
    );

    final icon = tester.widget<Icon>(find.byIcon(Icons.error_outline));
    expect(icon.color, tokens.toneInk(MuxTone.bad));
    expect(icon.size, 13);
  });

  testWidgets('MuxBadge exposes one semantic label without duplicate text', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(const MuxBadge(label: '3 alerts', tone: MuxTone.warn)),
      );

      expect(
        tester.getSemantics(find.byType(MuxBadge)),
        isSemantics(label: '3 alerts'),
      );
      expect(
        find.descendant(
          of: find.byType(MuxBadge),
          matching: find.byType(ExcludeSemantics),
        ),
        findsOneWidget,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('MuxBadge defaults to the muted tone', (tester) async {
    await tester.pumpWidget(_wrap(const MuxBadge(label: 'Idle')));

    final container = tester.widget<Container>(
      find.descendant(
        of: find.byType(MuxBadge),
        matching: find.byType(Container),
      ),
    );
    expect(
      (container.decoration! as BoxDecoration).color,
      tokens.toneTint(MuxTone.muted),
    );
    expect(
      tester.widget<Text>(find.text('Idle')).style!.color,
      tokens.toneInk(MuxTone.muted),
    );
  });
}
