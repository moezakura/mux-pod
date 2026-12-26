import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_top_bar.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _wrap(
  Widget appBar, {
  EdgeInsets padding = EdgeInsets.zero,
  EdgeInsets viewInsets = EdgeInsets.zero,
  Size? size,
}) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  builder: (context, appChild) => MediaQuery(
    data: MediaQuery.of(context).copyWith(
      padding: padding,
      viewInsets: viewInsets,
      size: size ?? MediaQuery.sizeOf(context),
    ),
    child: appChild!,
  ),
  home: Material(
    child: Align(alignment: Alignment.topCenter, child: appBar),
  ),
);

Finder _barSizedBox(double height) => find.descendant(
  of: find.byType(MuxTopBar),
  matching: find.byWidgetPredicate(
    (widget) => widget is SizedBox && widget.height == height,
  ),
);

void main() {
  const tokens = MuxTokens.dark;

  testWidgets('renders title, subtitle, count badge and actions at 52px', (
    tester,
  ) async {
    var actionsTap = 0;
    await tester.pumpWidget(
      _wrap(
        MuxTopBar(
          title: 'Servers',
          subtitle: '12 online',
          countBadge: '42',
          actions: [
            MuxIconButton(
              icon: Icons.add,
              tooltip: 'Add',
              onPressed: () => actionsTap++,
            ),
          ],
        ),
      ),
    );

    expect(find.text('Servers'), findsOneWidget);
    expect(find.text('12 online'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);

    final titleStyle = tester.widget<Text>(find.text('Servers')).style!;
    expect(titleStyle, tokens.textPageTitle);
    final subtitleStyle = tester.widget<Text>(find.text('12 online')).style!;
    expect(subtitleStyle.fontSize, tokens.textMeta.fontSize);
    expect(subtitleStyle.color, tokens.textMeta.color);

    final topBar = tester.widget<MuxTopBar>(find.byType(MuxTopBar));
    expect(topBar.preferredSize, const Size.fromHeight(MuxSizes.topBar));
    expect(_barSizedBox(MuxSizes.topBar), findsOneWidget);

    await tester.tap(find.byIcon(Icons.add));
    expect(actionsTap, 1);
  });

  testWidgets('large text keeps the title and action inside the bar', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        MediaQuery(
          data: const MediaQueryData(
            size: Size(390, 844),
            textScaler: TextScaler.linear(1.5),
          ),
          child: SizedBox(
            width: 390,
            child: MuxTopBar(
              title: 'Dashboard',
              subtitle: 'Servers and recent sessions',
              actions: [
                MuxIconButton(
                  icon: Icons.add,
                  tooltip: 'Add',
                  onPressed: () => taps++,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final bar = tester.getRect(find.byType(MuxTopBar));
    final title = tester.getRect(find.text('Dashboard'));
    expect(title.top, greaterThanOrEqualTo(bar.top));
    expect(title.bottom, lessThanOrEqualTo(bar.bottom));
    expect(
      title.right,
      lessThanOrEqualTo(tester.getTopLeft(find.byIcon(Icons.add)).dx),
    );
    await tester.tap(find.byIcon(Icons.add));
    expect(taps, 1);
  });

  testWidgets('preferredSize includes the bottom widget height', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTopBar(
          title: 'Home',
          bottom: PreferredSize(
            preferredSize: Size.fromHeight(30),
            child: SizedBox(height: 30),
          ),
        ),
      ),
    );

    expect(
      tester.widget<MuxTopBar>(find.byType(MuxTopBar)).preferredSize,
      const Size.fromHeight(MuxSizes.topBar + 30),
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is SizedBox && w.height == 30 && w.width == double.infinity,
      ),
      findsOneWidget,
    );
  });

  testWidgets('onTitleTap makes the title tappable and shows a chevron', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(MuxTopBar(title: 'Work', onTitleTap: () => taps++)),
    );

    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsOneWidget);
    await tester.tap(find.text('Work'));
    expect(taps, 1);
  });

  testWidgets('plain title is not tappable and has no chevron', (tester) async {
    await tester.pumpWidget(_wrap(const MuxTopBar(title: 'Work')));

    expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
    expect(find.byType(MuxTopBar), findsOneWidget);
  });

  testWidgets('slim mode hides subtitle and actions when keyboard is visible', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTopBar(
          title: 'Composer',
          subtitle: 'Hidden',
          actions: [Icon(Icons.add)],
        ),
        viewInsets: const EdgeInsets.only(bottom: 280),
      ),
    );

    expect(find.text('Composer'), findsOneWidget);
    expect(find.text('Hidden'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(_barSizedBox(MuxSizes.topBarSlim), findsOneWidget);
  });

  testWidgets('slim mode hides subtitle and actions on short screens', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTopBar(
          title: 'Compact',
          subtitle: 'Hidden',
          actions: [Icon(Icons.add)],
        ),
        size: const Size(400, 500),
      ),
    );

    expect(find.text('Hidden'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(_barSizedBox(MuxSizes.topBarSlim), findsOneWidget);
  });

  testWidgets('forceSlim drops subtitle and actions on a regular screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTopBar(
          title: 'Forced',
          subtitle: 'Hidden',
          actions: [Icon(Icons.add)],
          forceSlim: true,
        ),
      ),
    );

    expect(find.text('Hidden'), findsNothing);
    expect(find.byIcon(Icons.add), findsNothing);
    expect(_barSizedBox(MuxSizes.topBarSlim), findsOneWidget);
  });

  testWidgets('applies top safe-area inset above the bar', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const MuxTopBar(title: 'Home'),
        padding: const EdgeInsets.only(top: 24),
      ),
    );

    final root = tester.widget<Container>(
      find
          .descendant(
            of: find.byType(MuxTopBar),
            matching: find.byType(Container),
          )
          .first,
    );
    expect(root.padding, const EdgeInsets.only(top: 24));
  });

  testWidgets('shows hairline border by default and hides it when disabled', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(const MuxTopBar(title: 'Home')));

    final border = find.descendant(
      of: find.byType(MuxTopBar),
      matching: find.byWidgetPredicate((w) {
        if (w is! Container) return false;
        final foreground = w.foregroundDecoration;
        if (foreground is! BoxDecoration) return false;
        final decorationBorder = foreground.border;
        if (decorationBorder is! Border) return false;
        final bottom = decorationBorder.bottom;
        return bottom.width == 1 && bottom.color == tokens.l1;
      }),
    );
    expect(border, findsOneWidget);

    await tester.pumpWidget(
      _wrap(const MuxTopBar(title: 'Home', showBorder: false)),
    );
    expect(border, findsNothing);
  });

  testWidgets('MuxTopBarBackButton pops the route by default', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [MuxTokens.dark]),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const Scaffold(
                      body: Align(
                        alignment: Alignment.topLeft,
                        child: MuxTopBarBackButton(),
                      ),
                    ),
                  ),
                ),
                child: const Text('Push'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Push'));
    await tester.pumpAndSettle();
    expect(find.byType(MuxTopBarBackButton), findsOneWidget);

    await tester.tap(find.byType(MuxTopBarBackButton));
    await tester.pumpAndSettle();

    expect(find.byType(MuxTopBarBackButton), findsNothing);
    expect(find.text('Push'), findsOneWidget);
  });

  testWidgets('MuxTopBarBackButton honours custom onPressed and label', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _wrap(
        MuxTopBar(
          title: 'Detail',
          leading: MuxTopBarBackButton(
            label: 'Back to servers',
            onPressed: () => taps++,
          ),
        ),
      ),
    );

    expect(find.text('Back to servers'), findsOneWidget);
    expect(tester.widget<Text>(find.text('Back to servers')).maxLines, 2);
    await tester.tap(find.byType(MuxTopBarBackButton));
    expect(taps, 1);
  });

  testWidgets('back label ellipsizes on one line at large text scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: const [MuxTokens.dark]),
        home: Scaffold(
          body: Builder(
            builder: (context) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: const TextScaler.linear(1.6)),
              child: const Center(
                child: SizedBox(
                  width: 390,
                  child: MuxTopBar(
                    title: 'Edit Connection',
                    leading: MuxTopBarBackButton(label: 'Cancel'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    final label = tester.widget<Text>(find.text('Cancel'));
    expect(label.maxLines, 1);
    expect(label.overflow, TextOverflow.ellipsis);
    expect(tester.takeException(), isNull);
    expect(
      tester.getSize(find.byType(MuxTopBarBackButton)).height,
      lessThanOrEqualTo(MuxSizes.topBar),
    );
  });

  testWidgets('MuxTopBarBackButton has tooltip semantics and 44px target', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await tester.pumpWidget(
        _wrap(const MuxTopBar(title: 'Detail', leading: MuxTopBarBackButton())),
      );

      final tooltip = tester.widget<Tooltip>(find.byType(Tooltip));
      expect(tooltip.message, 'Back');
      expect(find.byTooltip('Back'), findsOneWidget);

      final size = tester.getSize(find.byType(MuxTopBarBackButton));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));

      expect(
        tester.getSemantics(find.byType(MuxTopBarBackButton)),
        isSemantics(label: 'Back', isButton: true, hasTapAction: true),
      );
    } finally {
      handle.dispose();
    }
  });
}
