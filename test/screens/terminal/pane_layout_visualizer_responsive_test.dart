import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/screens/terminal/pane_layout_visualizer.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_pane.dart';
import 'package:flutter_muxpod/services/tmux/commands/layout.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const panes = [
    MultiplexerPane(
      index: 1,
      id: '%0',
      active: true,
      left: 0,
      top: 0,
      width: 80,
      height: 24,
    ),
    MultiplexerPane(
      index: 2,
      id: '%1',
      left: 80,
      top: 0,
      width: 80,
      height: 24,
    ),
  ];

  Future<void> pumpVisualizer(
    WidgetTester tester, {
    required Size size,
    double bottomInset = 0,
    double textScale = 1,
    void Function(String paneId)? onPaneSelected,
    void Function(String paneId, SplitDirection direction)? onSplitRequested,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            viewInsets: EdgeInsets.only(bottom: bottomInset),
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: PaneLayoutVisualizer(
              panes: panes,
              activePaneId: '%0',
              onPaneSelected: onPaneSelected ?? (_) {},
              onSplitRequested: onSplitRequested ?? (_, _) {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets(
    'compact keyboard height falls back to split dialog without overflow',
    (tester) async {
      await pumpVisualizer(
        tester,
        size: const Size(320, 420),
        bottomInset: 260,
        textScale: 2,
      );

      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('terminal-pane-layout-%0')),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('terminal-pane-layout-%0')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(MuxSheet), findsOneWidget);
    },
  );

  testWidgets(
    'large text keeps inline split controls reachable at phone width',
    (tester) async {
      String? splitPaneId;
      SplitDirection? splitDirection;
      await pumpVisualizer(
        tester,
        size: const Size(390, 844),
        textScale: 2,
        onSplitRequested: (paneId, direction) {
          splitPaneId = paneId;
          splitDirection = direction;
        },
      );

      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const ValueKey('terminal-pane-layout-%0')));
      await tester.pump();

      final splitRight = find.byKey(const ValueKey('terminal-split-right-%0'));
      expect(splitRight, findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(splitRight);
      await tester.pump();

      expect(splitPaneId, '%0');
      expect(splitDirection, SplitDirection.horizontal);
    },
  );

  testWidgets(
    'rotating while inline split is active falls back without overflow',
    (tester) async {
      await pumpVisualizer(tester, size: const Size(390, 844), textScale: 2);

      await tester.tap(find.byKey(const ValueKey('terminal-pane-layout-%0')));
      await tester.pump();
      expect(
        find.byKey(const ValueKey('terminal-split-right-%0')),
        findsOneWidget,
      );

      await pumpVisualizer(tester, size: const Size(844, 390), textScale: 2);
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(const ValueKey('terminal-split-right-%0')),
        findsNothing,
      );

      await tester.tap(find.byKey(const ValueKey('terminal-pane-layout-%0')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(MuxSheet), findsOneWidget);
    },
  );
}
