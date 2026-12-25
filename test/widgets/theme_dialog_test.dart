import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/widgets/dialogs/theme_dialog.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';

void main() {
  group('ThemeDialog', () {
    testWidgets('displays all theme options', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(isDarkMode: true)),
        ),
      );

      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
    });

    testWidgets('dark mode is selected when isDarkMode is true', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(isDarkMode: true)),
        ),
      );

      final selectedRow = find.byWidgetPredicate(
        (widget) => widget is MuxRow && widget.selected,
      );
      expect(selectedRow, findsOneWidget);
      expect(tester.widget<MuxRow>(selectedRow).title, 'Dark');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('light mode is selected when isDarkMode is false', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(isDarkMode: false)),
        ),
      );

      final selectedRow = find.byWidgetPredicate(
        (widget) => widget is MuxRow && widget.selected,
      );
      expect(selectedRow, findsOneWidget);
      expect(tester.widget<MuxRow>(selectedRow).title, 'Light');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('selecting light returns false', (tester) async {
      bool? selectedTheme;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedTheme = await showMuxSheet<bool>(
                    context,
                    builder: (context, controller) =>
                        const ThemeDialog(isDarkMode: true),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(selectedTheme, false);
    });

    testWidgets('cancel returns null', (tester) async {
      bool? selectedTheme = true;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedTheme = await showMuxSheet<bool>(
                    context,
                    builder: (context, controller) =>
                        const ThemeDialog(isDarkMode: true),
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(selectedTheme, isNull);
    });
  });
}
