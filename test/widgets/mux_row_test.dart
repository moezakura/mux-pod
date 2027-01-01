import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_test/flutter_test.dart';

void _noop() {}

Widget _wrap(Widget child) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  home: Scaffold(
    body: Align(
      alignment: Alignment.topCenter,
      child: SizedBox(width: 360, child: child),
    ),
  ),
);

BoxDecoration _pressTint(WidgetTester tester) {
  final container = tester.widget<Container>(
    find
        .descendant(
          of: find.descendant(
            of: find.byType(MuxRow),
            matching: find.byType(AnimatedContainer),
          ),
          matching: find.byType(Container),
        )
        .first,
  );
  return container.decoration! as BoxDecoration;
}

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('row is 44px tall without subtitle and 56px with subtitle', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MuxRow(title: 'Single')));
    expect(tester.getSize(find.byType(MuxRow)).height, MuxSizes.row);

    await tester.pumpWidget(
      _wrap(const MuxRow(title: 'With sub', subtitle: 'Second line')),
    );
    expect(tester.getSize(find.byType(MuxRow)).height, MuxSizes.rowLg);
  });

  testWidgets('renders leading, title, subtitle, trailing and chevron', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxRow(
          leading: Icon(Icons.folder_outlined),
          title: 'Work',
          subtitle: '3 sessions',
          showChevron: true,
        ),
      ),
    );

    expect(find.byIcon(Icons.folder_outlined), findsOneWidget);
    expect(tester.widget<Text>(find.text('Work')).style!.color, tokens.t1);
    expect(
      tester.widget<Text>(find.text('3 sessions')).style!.color,
      tokens.t3,
    );
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(
      tester.widget<Icon>(find.byIcon(Icons.chevron_right)).color,
      tokens.t4,
    );
  });

  testWidgets('trailing widget replaces the chevron', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const MuxRow(title: 'Work', showChevron: true, trailing: Text('Open')),
      ),
    );

    expect(find.text('Open'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsNothing);
  });

  testWidgets('selected row paints fill3 background and selected semantics', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(MuxRow(title: 'Work', selected: true, onTap: _noop)),
      );

      final tint = find.descendant(
        of: find.byType(MuxRow),
        matching: find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == tokens.fill3,
        ),
      );
      expect(tint, findsOneWidget);
      expect(
        tester.getSemantics(find.byType(MuxRow)),
        isSemantics(
          label: 'Work',
          isSelected: true,
          isButton: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('unselected row has no fill3 background', (tester) async {
    await tester.pumpWidget(_wrap(const MuxRow(title: 'Work')));

    expect(
      find.descendant(
        of: find.byType(MuxRow),
        matching: find.byWidgetPredicate(
          (widget) => widget is ColoredBox && widget.color == tokens.fill3,
        ),
      ),
      findsNothing,
    );
  });

  testWidgets('destructive row uses badInk title and bad leading icon', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxRow(
          leading: Icon(Icons.delete_outline),
          title: 'Delete',
          destructive: true,
        ),
      ),
    );

    expect(
      tester.widget<Text>(find.text('Delete')).style!.color,
      tokens.badInk,
    );
    final iconTheme = tester.widget<IconTheme>(
      find
          .descendant(of: find.byType(MuxRow), matching: find.byType(IconTheme))
          .first,
    );
    expect(iconTheme.data.color, tokens.bad);
  });

  testWidgets('disabled row dims to t4 and ignores taps and long presses', (
    tester,
  ) async {
    var taps = 0;
    var longPresses = 0;
    await tester.pumpWidget(
      _wrap(
        MuxRow(
          title: 'Locked',
          subtitle: 'Unavailable',
          enabled: false,
          onTap: () => taps++,
          onLongPress: () => longPresses++,
        ),
      ),
    );

    expect(tester.widget<Text>(find.text('Locked')).style!.color, tokens.t4);
    expect(
      tester.widget<Text>(find.text('Unavailable')).style!.color,
      tokens.t4,
    );

    await tester.tap(find.byType(MuxRow));
    await tester.longPress(find.byType(MuxRow));
    await tester.pump();

    expect(taps, 0);
    expect(longPresses, 0);
  });

  testWidgets('onTap and onLongPress fire when enabled', (tester) async {
    var taps = 0;
    var longPresses = 0;
    await tester.pumpWidget(
      _wrap(
        MuxRow(
          title: 'Action',
          onTap: () => taps++,
          onLongPress: () => longPresses++,
        ),
      ),
    );

    await tester.tap(find.byType(MuxRow));
    await tester.longPress(find.byType(MuxRow));
    await tester.pump();

    expect(taps, 1);
    expect(longPresses, 1);
  });

  testWidgets('pressing the row shows MuxPress fill2 tint', (tester) async {
    await tester.pumpWidget(_wrap(MuxRow(title: 'Tint', onTap: _noop)));

    expect(_pressTint(tester).color, Colors.transparent);

    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(MuxRow)),
    );
    await tester.pump();
    expect(_pressTint(tester).color, tokens.fill2);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('MuxSection shows header style/semantics and inset dividers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(
          const MuxSection(
            title: 'Servers',
            children: [
              MuxRow(title: 'One'),
              MuxRow(title: 'Two'),
              MuxRow(title: 'Three'),
            ],
          ),
        ),
      );

      expect(
        tester.getSemantics(find.text('Servers')),
        isSemantics(label: 'Servers', isHeader: true),
      );
      final headerStyle = tester.widget<Text>(find.text('Servers')).style!;
      expect(headerStyle.fontSize, tokens.textSection.fontSize);
      expect(headerStyle.fontWeight, tokens.textSection.fontWeight);
      expect(headerStyle.color, tokens.textSection.color);
      final headerPadding = tester.widget<Padding>(
        find
            .ancestor(of: find.text('Servers'), matching: find.byType(Padding))
            .first,
      );
      expect(
        headerPadding.padding,
        const EdgeInsets.only(left: 16, top: 22, bottom: 8),
      );

      final dividers = tester
          .widgetList<Container>(
            find.descendant(
              of: find.byType(MuxSection),
              matching: find.byType(Container),
            ),
          )
          .where(
            (c) =>
                c.constraints?.maxHeight == 1 &&
                c.constraints?.minHeight == 1 &&
                c.margin != null &&
                c.color == tokens.l1,
          )
          .toList();
      expect(dividers, hasLength(2));
      expect(
        dividers.every((c) => c.margin == const EdgeInsets.only(left: 62)),
        isTrue,
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('MuxSection diverts custom indent and can hide dividers', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxSection(
          dividerIndent: 16,
          children: [
            MuxRow(title: 'One'),
            MuxRow(title: 'Two'),
          ],
        ),
      ),
    );

    final divider = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(MuxSection),
            matching: find.byType(Container),
          ),
        )
        .singleWhere((c) => c.constraints?.maxHeight == 1 && c.margin != null);
    expect(divider.margin, const EdgeInsets.only(left: 16));

    await tester.pumpWidget(
      _wrap(
        const MuxSection(
          showDivider: false,
          children: [
            MuxRow(title: 'One'),
            MuxRow(title: 'Two'),
          ],
        ),
      ),
    );

    final dividers = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(MuxSection),
            matching: find.byType(Container),
          ),
        )
        .where((c) => c.constraints?.maxHeight == 1 && c.margin != null);
    expect(dividers, isEmpty);
  });
}
