import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_pane.dart';
import 'package:flutter_muxpod/services/tmux/tmux_models.dart';
import 'package:flutter_muxpod/widgets/dialogs/resize/resize_previews.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const panes = [
    MultiplexerPane(index: 1, id: 'p1', left: 0, top: 0, width: 0, height: 0),
    MultiplexerPane(index: 2, id: 'p2', left: 0, top: 0, width: 80, height: 24),
  ];

  testWidgets('resize previews fit compact IME and large text', (tester) async {
    tester.view.physicalSize = const Size(320, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: MediaQuery(
          data: const MediaQueryData(
            size: Size(320, 420),
            viewInsets: EdgeInsets.only(bottom: 260),
            textScaler: TextScaler.linear(2),
          ),
          child: Builder(
            builder: (context) {
              final l10n = AppLocalizations.of(context);
              return Scaffold(
                body: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      PaneGridPreview(
                        allPanes: panes,
                        highlightPaneId: 'p2',
                        previewPaneId: 'p1',
                        previewCols: 500,
                        previewRows: 1,
                        showEstimatedLabel: true,
                        l10n: l10n,
                      ),
                      HerdrLayoutPreview(cols: 1, rows: 500, l10n: l10n),
                      WindowGridPreview(
                        window: TmuxWindow(
                          index: 0,
                          name:
                              'a very long window name that must ellipsize at large text scale',
                        ),
                        panes: const [],
                        currentCols: 80,
                        currentRows: 24,
                        l10n: l10n,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Estimated'), findsOneWidget);
  });
}
