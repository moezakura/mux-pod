import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';
import 'package:flutter_muxpod/widgets/mux_glass.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

Future<BuildContext> _pumpHost(
  WidgetTester tester, {
  Size size = const Size(390, 844),
  bool highContrast = false,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
  late BuildContext captured;
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.dark,
      builder: highContrast
          ? (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(highContrast: true),
              child: child!,
            )
          : null,
      home: Builder(
        builder: (context) {
          captured = context;
          return const Scaffold(body: SizedBox.expand());
        },
      ),
    ),
  );
  return captured;
}

Color? _sheetFillColor(WidgetTester tester) {
  final decorations = tester
      .widgetList<DecoratedBox>(
        find.ancestor(
          of: find.byType(MuxSheet),
          matching: find.byType(DecoratedBox),
        ),
      )
      .map((box) => box.decoration)
      .whereType<BoxDecoration>()
      .where((decoration) => decoration.color != null)
      .toList();
  return decorations.isEmpty ? null : decorations.first.color;
}

void main() {
  testWidgets('floating menu and last action clear system navigation', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await tester.pump();
    showMuxSheet<void>(
      context,
      builder: (_, controller) => const MuxSheet(
        title: 'Session',
        child: SizedBox(height: 44, child: Text('Last action')),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getBottomLeft(find.byType(MuxSheet)).dy, lessThan(844 - 48));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  });

  testWidgets('short content floats at content height and barrier dismisses', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final future = showMuxSheet<String>(
      context,
      builder: (_, controller) => MuxSheet(
        title: 'Menu',
        child: const SizedBox(
          height: 44,
          child: Center(child: Text('One row')),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Menu'), findsOneWidget);
    expect(find.text('One row'), findsOneWidget);
    expect(tester.getSize(find.byType(MuxSheet)).height, lessThan(300));

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(await future, isNull);
  });

  testWidgets('medium sheet floats with translucent glass and blur', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    late MuxSheetController sheet;
    final future = showMuxSheet<void>(
      context,
      builder: (_, controller) {
        sheet = controller;
        return MuxSheet(
          title: 'Glass',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
    final fill = _sheetFillColor(tester);
    expect(fill, isNotNull);
    expect(fill!.a, lessThan(1));
    expect(fill.withValues(alpha: 1), const Color(0xFF232326));

    sheet.close();
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets('sheet barrier uses sheetScrim instead of modalDim', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    late MuxSheetController sheet;
    final future = showMuxSheet<void>(
      context,
      builder: (_, controller) {
        sheet = controller;
        return MuxSheet(
          title: 'Scrim',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();

    final barriers = tester
        .widgetList<ModalBarrier>(find.byType(ModalBarrier))
        .map((barrier) => barrier.color)
        .toList();
    expect(barriers, contains(Colors.black.withValues(alpha: 0.30)));
    expect(barriers, isNot(contains(Colors.black.withValues(alpha: 0.55))));

    sheet.close();
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets('large sheet opens with a translucent blurred backdrop', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    late MuxSheetController sheet;
    final future = showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (_, controller) {
        sheet = controller;
        return MuxSheet(
          title: 'Glass',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(_sheetFillColor(tester)!.a, lessThan(1));

    sheet.close();
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets('high contrast sheet falls back to an opaque face without blur', (
    tester,
  ) async {
    final context = await _pumpHost(tester, highContrast: true);
    late MuxSheetController sheet;
    final future = showMuxSheet<void>(
      context,
      builder: (_, controller) {
        sheet = controller;
        return MuxSheet(
          title: 'Contrast',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsNothing);
    expect(_sheetFillColor(tester), const Color(0xFF232326));

    sheet.close();
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets('pane context and Done stay visible together at phone width', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final future = showMuxSheet<bool>(
      context,
      builder: (_, controller) => MuxSheet(
        leadingIcon: Icons.terminal,
        title: 'Pane 1',
        subtitle: 'work · shell',
        doneLabel: 'Done',
        onDone: () => controller.close(true),
        child: const SizedBox(height: 44),
      ),
    );
    await tester.pumpAndSettle();
    final icon = tester.getRect(find.byIcon(Icons.terminal));
    final subtitle = tester.getRect(find.text('work · shell'));
    final done = tester.getRect(find.text('Done'));
    expect(icon.right, lessThan(subtitle.left));
    expect(subtitle.right, lessThan(done.left));
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(await future, isTrue);
  });

  testWidgets('destructive confirm uses filled expanded actions', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final future = showMuxConfirm(
      context,
      title: 'Delete connection?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete connection',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    await tester.pumpAndSettle();

    final confirm = tester.widget<MuxButton>(
      find.ancestor(
        of: find.text('Delete connection'),
        matching: find.byType(MuxButton),
      ),
    );
    expect(confirm.variant, MuxButtonVariant.dangerFilled);
    expect(confirm.expanded, isTrue);
    final cancel = tester.widget<MuxButton>(
      find.ancestor(of: find.text('Cancel'), matching: find.byType(MuxButton)),
    );
    expect(cancel.expanded, isTrue);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await future, isFalse);
  });

  testWidgets('controller reports closed after barrier dismissal', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    late MuxSheetController controller;
    showMuxSheet<void>(
      context,
      builder: (_, c) {
        controller = c;
        return MuxSheet(
          title: 'Menu',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();
    expect(controller.isClosed, isFalse);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(controller.isClosed, isTrue);
  });

  testWidgets('header Done closes with the chosen result', (tester) async {
    final context = await _pumpHost(tester);
    final future = showMuxSheet<String>(
      context,
      builder: (_, controller) => MuxSheet(
        title: 'Ask',
        cancelLabel: 'Cancel',
        doneLabel: 'Done',
        onCancel: () => controller.close('cancel'),
        onDone: () => controller.close('done'),
        child: const SizedBox(height: 44),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(await future, 'done');
  });

  testWidgets('showMuxConfirm returns false on cancel and true on confirm', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final first = showMuxConfirm(
      context,
      title: 'Delete?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    await tester.pumpAndSettle();
    expect(find.text('Delete?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await first, isFalse);

    final second = showMuxConfirm(
      context,
      title: 'Delete?',
      message: 'This cannot be undone.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      destructive: true,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(await second, isTrue);
  });

  testWidgets('choice sheet highlights selection and returns tapped value', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final future = showMuxChoiceSheet<String>(
      context,
      title: 'Pick one',
      selected: 'a',
      cancelLabel: 'Cancel',
      choices: const [
        MuxChoice(value: 'a', label: 'Alpha'),
        MuxChoice(value: 'b', label: 'Beta'),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    await tester.tap(find.text('Beta'));
    await tester.pumpAndSettle();
    expect(await future, 'b');

    final cancelFuture = showMuxChoiceSheet<String>(
      context,
      title: 'Pick one',
      cancelLabel: 'Cancel',
      choices: const [MuxChoice(value: 'a', label: 'Alpha')],
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(await cancelFuture, isNull);
  });

  testWidgets('large detent fills to below the top bar', (tester) async {
    final context = await _pumpHost(tester);
    final future = showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (_, controller) => MuxSheet(
        title: 'Large',
        foot: SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () => controller.close(),
            child: const Text('Apply'),
          ),
        ),
        child: const SizedBox(height: 40, child: Text('Body')),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(MuxSheet)).height,
      closeTo(844 - 52 - 6, 1.0),
    );
    expect(find.text('Apply'), findsOneWidget);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    await future;
  });

  testWidgets(
    'body drag expands before scrolling and keeps the bottom anchored',
    (tester) async {
      final context = await _pumpHost(tester);
      showMuxSheet<void>(
        context,
        builder: (_, controller) => const MuxSheet(
          title: 'Pane',
          child: Column(
            children: [Text('First'), SizedBox(height: 1200), Text('Last')],
          ),
        ),
      );
      await tester.pumpAndSettle();
      final sheet = find.byType(MuxSheet);
      final medium = tester.getRect(sheet);
      final fill = _sheetFillColor(tester);
      final blur = tester
          .widget<BackdropFilter>(find.byType(BackdropFilter))
          .filter;
      void expectSameGlass() {
        expect(_sheetFillColor(tester), fill);
        expect(
          tester.widget<BackdropFilter>(find.byType(BackdropFilter)).filter,
          blur,
        );
      }

      final gesture = await tester.startGesture(medium.center);
      await gesture.moveBy(const Offset(0, -30));
      await gesture.moveBy(const Offset(0, -170));
      await tester.pump();
      final moving = tester.getRect(sheet);
      expectSameGlass();
      expect(moving.top, lessThan(medium.top - 120));
      expect(moving.bottom, greaterThanOrEqualTo(medium.bottom));
      await gesture.up();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(sheet).dy, closeTo(58, 1));
      expect(find.text('First').hitTestable(), findsOneWidget);
      expectSameGlass();
      await tester.drag(sheet, const Offset(0, -650));
      await tester.pumpAndSettle();
      expect(find.text('Last').hitTestable(), findsOneWidget);
      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
    },
  );

  testWidgets('short selector never expands into empty space', (tester) async {
    final context = await _pumpHost(tester);
    showMuxSheet<void>(
      context,
      builder: (_, controller) =>
          const MuxSheet(title: 'Select Pane', child: SizedBox(height: 120)),
    );
    await tester.pumpAndSettle();
    final sheet = find.byType(MuxSheet);
    final before = tester.getRect(sheet);
    await tester.drag(sheet, const Offset(0, -200));
    await tester.pumpAndSettle();
    expect(tester.getRect(sheet), before);
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  });

  testWidgets('large sheet paints through navigation but keeps actions clear', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    tester.view.padding = const FakeViewPadding(bottom: 48);
    await tester.pump();
    showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (_, controller) => const MuxSheet(
        title: 'Pane',
        foot: Text('Apply'),
        child: SizedBox(height: 1200),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      tester.getRect(find.byType(MuxGlass)),
      const Rect.fromLTRB(0, 58, 390, 844),
    );
    expect(tester.getBottomLeft(find.text('Apply')).dy, lessThan(796));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  });

  testWidgets('pulling a large list down from its top collapses the panel', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (_, controller) =>
          const MuxSheet(title: 'Pane', child: SizedBox(height: 1500)),
    );
    await tester.pumpAndSettle();
    final sheet = find.byType(MuxSheet);
    await tester.drag(sheet, const Offset(0, -240));
    await tester.pumpAndSettle();
    await tester.drag(sheet, const Offset(0, 110));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(sheet).dy, closeTo(58, 1));
    await tester.dragFrom(const Offset(180, 220), const Offset(0, 390));
    await tester.pumpAndSettle();
    expect(tester.getSize(sheet).height, closeTo(844 * .55, 1));
    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
  });

  testWidgets('dragging below the dismiss threshold pops the sheet', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    final future = showMuxSheet<void>(
      context,
      builder: (_, controller) =>
          MuxSheet(title: 'Drag me', child: const SizedBox(height: 44)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Drag me'), findsOneWidget);
    await tester.drag(find.text('Drag me'), const Offset(0, 220));
    await tester.pumpAndSettle();
    await future;
    expect(find.text('Drag me'), findsNothing);
  });

  testWidgets('pushed page shows back control and pops before closing', (
    tester,
  ) async {
    final context = await _pumpHost(tester);
    late MuxSheetController sheet;
    final future = showMuxSheet<String>(
      context,
      builder: (_, controller) {
        sheet = controller;
        return MuxSheet(
          title: 'Root',
          child: const SizedBox(height: 44, child: Text('Root body')),
        );
      },
    );
    await tester.pumpAndSettle();

    sheet.pushPage(const MuxSheetPage(title: 'Child', builder: _childPage));
    await tester.pumpAndSettle();
    expect(find.text('Child'), findsOneWidget);
    expect(find.text('Child body'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Root body'), findsOneWidget);

    sheet.close('done');
    await tester.pumpAndSettle();
    expect(await future, 'done');
  });

  testWidgets('keyboard viewInsets reduce sheet height and keep it above', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    late BuildContext captured;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark,
        home: Builder(
          builder: (context) {
            captured = context;
            return const Scaffold(body: SizedBox.expand());
          },
        ),
      ),
    );
    final future = showMuxSheet<void>(
      captured,
      initialDetent: MuxSheetDetent.large,
      builder: (_, controller) => MuxSheet(
        title: 'Keyboard',
        foot: SizedBox(
          height: 50,
          child: FilledButton(
            onPressed: () => controller.close(),
            child: const Text('Close'),
          ),
        ),
        child: const SizedBox(height: 40),
      ),
    );
    await tester.pumpAndSettle();
    final sheetRect = tester.getRect(find.byType(MuxSheet));
    expect(sheetRect.bottom, lessThanOrEqualTo(844 - 300 + 1));
    expect(sheetRect.height, closeTo(844 - 300 - 52 - 6, 1.0));
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
    await future;
  });
}

Widget _childPage(BuildContext context) =>
    const SizedBox(height: 44, child: Text('Child body'));
