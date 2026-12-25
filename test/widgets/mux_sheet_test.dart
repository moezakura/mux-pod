import 'package:flutter/material.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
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

  testWidgets('sheet barrier uses the Tern sheet scrim instead of modalDim', (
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

  testWidgets('large sheet is opaque and does not blur its backdrop', (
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
          title: 'Solid',
          child: const SizedBox(height: 44, child: Text('Body')),
        );
      },
    );
    await tester.pumpAndSettle();

    expect(find.byType(BackdropFilter), findsNothing);
    final fill = _sheetFillColor(tester);
    expect(fill, const Color(0xFF232326));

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
