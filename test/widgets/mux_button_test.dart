import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

Widget _wrap(Widget child) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  home: Scaffold(body: Center(child: child)),
);

BoxDecoration _buttonDecoration(WidgetTester tester, String label) {
  final containers = tester.widgetList<AnimatedContainer>(
    find.ancestor(
      of: find.text(label),
      matching: find.byType(AnimatedContainer),
    ),
  );
  final surface = containers.firstWhere((c) => c.constraints != null);
  return surface.decoration! as BoxDecoration;
}

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('primary variant uses accentFill background and white label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Connect',
          variant: MuxButtonVariant.primary,
          onPressed: _noop,
        ),
      ),
    );

    expect(_buttonDecoration(tester, 'Connect').color, tokens.accentFill);
    expect(
      tester.widget<Text>(find.text('Connect')).style!.color,
      Colors.white,
    );
    expect(tester.getSize(find.byType(MuxButton)).height, MuxSizes.ctlH);
  });

  testWidgets('default variant uses fill2 background and t1 label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Default',
          variant: MuxButtonVariant.default_,
          onPressed: _noop,
        ),
      ),
    );

    expect(_buttonDecoration(tester, 'Default').color, tokens.fill2);
    expect(tester.widget<Text>(find.text('Default')).style!.color, tokens.t1);
  });

  testWidgets('dangerFilled variant uses badFill with an on-accent label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Delete',
          variant: MuxButtonVariant.dangerFilled,
          onPressed: _noop,
        ),
      ),
    );

    expect(_buttonDecoration(tester, 'Delete').color, tokens.badFill);
    expect(
      tester.widget<Text>(find.text('Delete')).style!.color,
      MuxTokens.onAccent,
    );
  });

  testWidgets('quiet variant is transparent with t2 label', (tester) async {
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Cancel',
          variant: MuxButtonVariant.quiet,
          onPressed: _noop,
        ),
      ),
    );

    expect(_buttonDecoration(tester, 'Cancel').color, Colors.transparent);
    expect(tester.widget<Text>(find.text('Cancel')).style!.color, tokens.t2);
  });

  testWidgets('danger variant is transparent with badInk label', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Delete',
          variant: MuxButtonVariant.danger,
          onPressed: _noop,
        ),
      ),
    );

    expect(_buttonDecoration(tester, 'Delete').color, Colors.transparent);
    expect(
      tester.widget<Text>(find.text('Delete')).style!.color,
      tokens.badInk,
    );
  });

  testWidgets('shows an optional icon and fires onPressed', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Add server',
          icon: Icons.add,
          onPressed: () => taps++,
        ),
      ),
    );

    expect(find.byIcon(Icons.add), findsOneWidget);
    await tester.tap(find.byType(MuxButton));
    expect(taps, 1);
  });

  testWidgets('disabled button ignores taps and reports disabled semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(_wrap(const MuxButton(label: 'Disabled')));

      await tester.tap(find.byType(MuxButton));
      await tester.pump();

      expect(
        tester.getSemantics(find.byType(MuxButton)),
        isSemantics(label: 'Disabled', isButton: true, isEnabled: false),
      );
      expect(find.byType(Opacity), findsOneWidget);
      expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.4);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('disabled filled variants keep a readable neutral label', (
    tester,
  ) async {
    for (final variant in [
      MuxButtonVariant.primary,
      MuxButtonVariant.dangerFilled,
    ]) {
      await tester.pumpWidget(
        _wrap(MuxButton(label: 'Save', variant: variant)),
      );

      expect(_buttonDecoration(tester, 'Save').color, tokens.fill2);
      expect(tester.widget<Text>(find.text('Save')).style!.color, tokens.t2);
      expect(
        find.ancestor(of: find.text('Save'), matching: find.byType(Opacity)),
        findsNothing,
      );
    }
  });

  testWidgets('enabled button exposes button semantics with tap action', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(MuxButton(label: 'Save', onPressed: _noop)),
      );

      expect(
        tester.getSemantics(find.byType(MuxButton)),
        isSemantics(
          label: 'Save',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('busy button shows a spinner, hides label and ignores taps', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        MuxButton(
          label: 'Saving',
          variant: MuxButtonVariant.primary,
          busy: true,
          onPressed: () => taps++,
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    final opacity = tester.widget<Opacity>(
      find
          .ancestor(of: find.text('Saving'), matching: find.byType(Opacity))
          .first,
    );
    expect(opacity.opacity, 0);

    await tester.tap(find.byType(MuxButton));
    await tester.pump();
    expect(taps, 0);
  });

  testWidgets('expanded button fills available width; default stays compact', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        SizedBox(
          width: 300,
          child: MuxButton(label: 'Expanded', expanded: true, onPressed: _noop),
        ),
      ),
    );
    expect(tester.getSize(find.byType(MuxButton)).width, 300);

    await tester.pumpWidget(
      _wrap(MuxButton(label: 'Compact', onPressed: _noop)),
    );
    expect(tester.getSize(find.byType(MuxButton)).width, lessThan(300));
  });

  testWidgets('expanded label wraps and grows at large text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [MuxTokens.dark]),
        home: Scaffold(
          body: Center(
            child: Builder(
              builder: (context) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: const TextScaler.linear(1.6)),
                child: SizedBox(
                  width: 150,
                  child: MuxButton(
                    label: 'Test connection',
                    expanded: true,
                    minHeight: 50,
                    onPressed: _noop,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final label = tester.widget<Text>(find.text('Test connection'));
    expect(label.maxLines, 2);
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(MuxButton)).height, greaterThan(50));
  });

  testWidgets('minHeight never drops below the 44px control height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(MuxButton(label: 'Tiny', minHeight: 20, onPressed: _noop)),
    );

    expect(tester.getSize(find.byType(MuxButton)).height, MuxSizes.ctlH);
  });

  testWidgets('MuxIconButton is 44px, has tooltip, semantics and tap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      var taps = 0;
      await tester.pumpWidget(
        _wrap(
          MuxIconButton(
            icon: Icons.add,
            tooltip: 'Add server',
            onPressed: () => taps++,
          ),
        ),
      );

      expect(find.byTooltip('Add server'), findsOneWidget);
      expect(
        tester.widget<Tooltip>(find.byType(Tooltip)).message,
        'Add server',
      );
      expect(tester.getSize(find.byType(MuxIconButton)), const Size(44, 44));
      expect(tester.widget<Icon>(find.byIcon(Icons.add)).color, tokens.t2);
      expect(
        tester.getSemantics(find.byType(MuxIconButton)),
        isSemantics(
          label: 'Add server',
          isButton: true,
          isEnabled: true,
          hasTapAction: true,
        ),
      );

      await tester.tap(find.byType(MuxIconButton));
      expect(taps, 1);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('MuxIconButton disabled uses t4 and exposes disabled semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(const MuxIconButton(icon: Icons.more_vert, tooltip: 'More')),
      );

      expect(
        tester.widget<Icon>(find.byIcon(Icons.more_vert)).color,
        tokens.t4,
      );
      expect(
        tester.getSemantics(find.byType(MuxIconButton)),
        isSemantics(label: 'More', isButton: true, isEnabled: false),
      );

      await tester.tap(find.byType(MuxIconButton));
      await tester.pump();
    } finally {
      handle.dispose();
    }
  });
}
