import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_bottom_nav.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';
import 'package:flutter_test/flutter_test.dart';

const _destinations = [
  MuxNavDestination(
    icon: Icons.terminal_outlined,
    selectedIcon: Icons.terminal,
    label: 'Terminal',
  ),
  MuxNavDestination(
    icon: Icons.dns_outlined,
    selectedIcon: Icons.dns,
    label: 'Servers',
  ),
  MuxNavDestination(
    icon: Icons.vpn_key_outlined,
    selectedIcon: Icons.vpn_key,
    label: 'Keys',
  ),
  MuxNavDestination(icon: Icons.folder_outlined, label: 'Files'),
  MuxNavDestination(icon: Icons.settings_outlined, label: 'Settings'),
];

Widget _wrap({
  EdgeInsets padding = EdgeInsets.zero,
  int currentIndex = 0,
  ValueChanged<int>? onSelected,
  double textScale = 1.0,
}) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  builder: (context, appChild) => MediaQuery(
    data: MediaQuery.of(
      context,
    ).copyWith(padding: padding, textScaler: TextScaler.linear(textScale)),
    child: appChild!,
  ),
  home: Material(
    child: Align(
      alignment: Alignment.bottomCenter,
      child: MuxBottomNav(
        destinations: _destinations,
        currentIndex: currentIndex,
        onSelected: onSelected ?? (_) {},
      ),
    ),
  ),
);

BoxDecoration _barDecoration(WidgetTester tester) {
  final box = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: find.byType(MuxBottomNav),
          matching: find.byType(DecoratedBox),
        )
        .first,
  );
  return box.decoration as BoxDecoration;
}

Finder _semanticsNode(String label) => find.descendant(
  of: find.byType(MuxBottomNav),
  matching: find.byWidgetPredicate(
    (widget) => widget is Semantics && widget.properties.label == label,
  ),
);

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('renders five equal-width items with 44px+ hit targets', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());

    final presses = find.byType(MuxPress);
    expect(presses, findsNWidgets(5));

    final widths = <double>[];
    for (var i = 0; i < 5; i++) {
      final size = tester.getSize(presses.at(i));
      widths.add(size.width);
      expect(size.height, MuxSizes.bottomNav);
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
    }
    expect(
      widths.reduce((a, b) => a > b ? a : b) -
          widths.reduce((a, b) => a < b ? a : b),
      lessThan(0.01),
    );
  });

  testWidgets('tap reports the tapped destination index', (tester) async {
    final taps = <int>[];
    await tester.pumpWidget(_wrap(onSelected: taps.add));

    await tester.tap(find.text('Servers'));
    await tester.tap(find.text('Settings'));
    await tester.pump();

    expect(taps, [1, 4]);
  });

  testWidgets('selected item exposes selected button semantics and label', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(_wrap(currentIndex: 1));

      expect(
        tester.getSemantics(_semanticsNode('Servers')),
        isSemantics(
          label: 'Servers',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
      expect(
        tester.getSemantics(_semanticsNode('Terminal')),
        isSemantics(
          label: 'Terminal',
          isButton: true,
          isSelected: false,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('selected item uses accentInk/w600 and selectedIcon; others t3', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(currentIndex: 0));

    expect(find.byIcon(Icons.terminal), findsOneWidget);
    expect(find.byIcon(Icons.terminal_outlined), findsNothing);
    expect(find.byIcon(Icons.dns_outlined), findsOneWidget);
    expect(find.byIcon(Icons.dns), findsNothing);

    final selectedText = tester.widget<Text>(find.text('Terminal'));
    expect(selectedText.style!.color, tokens.accentInk);
    expect(selectedText.style!.fontWeight, FontWeight.w600);

    final unselectedText = tester.widget<Text>(find.text('Servers'));
    expect(unselectedText.style!.color, tokens.t3);
    expect(unselectedText.style!.fontWeight, FontWeight.w500);
  });

  testWidgets('bar is bg2 with l1 top hairline, no gradient or shadow', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());

    final decoration = _barDecoration(tester);
    expect(decoration.color, tokens.bg2);
    expect(
      decoration.border,
      Border(top: BorderSide(color: tokens.l1, width: 1)),
    );
    expect(decoration.gradient, isNull);
    expect(decoration.boxShadow, anyOf(isNull, isEmpty));

    for (final box in tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.byType(MuxBottomNav),
        matching: find.byType(DecoratedBox),
      ),
    )) {
      final dec = box.decoration;
      if (dec is BoxDecoration) {
        expect(dec.gradient, isNull);
        expect(dec.boxShadow, anyOf(isNull, isEmpty));
      }
    }
  });

  testWidgets('fits long labels at 320px and 2x text scale', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(textScale: 2.0));

    expect(tester.takeException(), isNull);
    for (final label in ['Terminal', 'Servers', 'Keys', 'Files', 'Settings']) {
      expect(find.text(label), findsOneWidget);
      final text = tester.widget<Text>(find.text(label));
      final renderedSize = text.textScaler!.scale(tokens.textCap.fontSize!);
      expect(renderedSize, greaterThanOrEqualTo(11));
    }
  });

  testWidgets('adds bottom safe-area inset below the 56px bar', (tester) async {
    await tester.pumpWidget(_wrap(padding: const EdgeInsets.only(bottom: 24)));

    expect(
      tester.getSize(find.byType(MuxBottomNav)).height,
      MuxSizes.bottomNav + 24,
    );
  });
}
