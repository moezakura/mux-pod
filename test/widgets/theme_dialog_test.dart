import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/settings_state.dart';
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
          home: Scaffold(body: ThemeDialog(currentMode: AppThemeMode.dark)),
        ),
      );

      expect(find.text('Theme'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('AMOLED black'), findsOneWidget);
    });

    testWidgets('dark mode is selected when currentMode is dark', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(currentMode: AppThemeMode.dark)),
        ),
      );

      final selectedRow = find.byWidgetPredicate(
        (widget) => widget is MuxRow && widget.selected,
      );
      expect(selectedRow, findsOneWidget);
      expect(tester.widget<MuxRow>(selectedRow).title, 'Dark');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('light mode is selected when currentMode is light', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(currentMode: AppThemeMode.light)),
        ),
      );

      final selectedRow = find.byWidgetPredicate(
        (widget) => widget is MuxRow && widget.selected,
      );
      expect(selectedRow, findsOneWidget);
      expect(tester.widget<MuxRow>(selectedRow).title, 'Light');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('AMOLED mode is selected when currentMode is amoled', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: ThemeDialog(currentMode: AppThemeMode.amoled)),
        ),
      );

      final selectedRow = find.byWidgetPredicate(
        (widget) => widget is MuxRow && widget.selected,
      );
      expect(selectedRow, findsOneWidget);
      expect(tester.widget<MuxRow>(selectedRow).title, 'AMOLED black');
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);
    });

    testWidgets('selecting light returns light', (tester) async {
      AppThemeMode? selectedTheme;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedTheme = await showMuxSheet<AppThemeMode>(
                    context,
                    builder: (context, controller) =>
                        const ThemeDialog(currentMode: AppThemeMode.dark),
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

      expect(selectedTheme, AppThemeMode.light);
    });

    testWidgets('selecting AMOLED returns amoled', (tester) async {
      AppThemeMode? selectedTheme;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedTheme = await showMuxSheet<AppThemeMode>(
                    context,
                    builder: (context, controller) =>
                        const ThemeDialog(currentMode: AppThemeMode.dark),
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

      await tester.tap(find.text('AMOLED black'));
      await tester.pumpAndSettle();

      expect(selectedTheme, AppThemeMode.amoled);
    });

    testWidgets('cancel returns null', (tester) async {
      AppThemeMode? selectedTheme = AppThemeMode.dark;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  selectedTheme = await showMuxSheet<AppThemeMode>(
                    context,
                    builder: (context, controller) =>
                        const ThemeDialog(currentMode: AppThemeMode.dark),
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
