import 'package:flutter/material.dart';
import 'package:flutter_muxpod/screens/settings/widgets/settings_section_header.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_muxpod/widgets/mux_switch.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

void main() {
  group('Display category', () {
    Finder toggleRow(String label) =>
        find.ancestor(of: find.text(label), matching: find.byType(MuxRow));

    Finder toggleSwitch(String label) =>
        find.descendant(of: toggleRow(label), matching: find.byType(MuxSwitch));

    Finder choiceRow(String label) => find.ancestor(
      of: find.descendant(
        of: find.byType(MuxSheet),
        matching: find.text(label),
      ),
      matching: find.byType(MuxRow),
    );

    testWidgets('Theme picker selects AMOLED black and preserves dark/light', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      expect(find.text('Dark'), findsOneWidget);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('AMOLED black'), findsOneWidget);
      expect(tester.widget<MuxRow>(choiceRow('Dark')).selected, isTrue);
      expect(
        tester.widget<MuxRow>(choiceRow('AMOLED black')).selected,
        isFalse,
      );

      await tester.tap(choiceRow('AMOLED black'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('AMOLED black'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('settings_dark_mode'), isTrue);
      expect(prefs.getBool('settings_amoled_mode'), isTrue);

      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      expect(tester.widget<MuxRow>(choiceRow('AMOLED black')).selected, isTrue);
      await tester.tap(choiceRow('Dark'));
      await tester.pumpAndSettle();

      expect(find.text('Dark'), findsOneWidget);
      expect(prefs.getBool('settings_dark_mode'), isTrue);
      expect(prefs.getBool('settings_amoled_mode'), isFalse);

      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(choiceRow('Light'));
      await tester.pumpAndSettle();

      expect(find.text('Light'), findsOneWidget);
      expect(prefs.getBool('settings_dark_mode'), isFalse);
      expect(prefs.getBool('settings_amoled_mode'), isFalse);
    });

    testWidgets('Ultra requires explicit opt-in and resets on theme change', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        'settings_dark_mode': true,
        'settings_amoled_mode': true,
      });
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');
      expect(
        tester.widget<MuxSwitch>(toggleSwitch('AMOLED Ultra')).value,
        isFalse,
      );
      await tester.tap(toggleSwitch('AMOLED Ultra'));
      await tester.pumpAndSettle();
      expect(find.text('50%'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('settings_ultra_dim'), 50);
      await tester.tap(find.text('Theme'));
      await tester.pumpAndSettle();
      await tester.tap(choiceRow('Light'));
      await tester.pumpAndSettle();
      expect(find.text('AMOLED Ultra'), findsNothing);
      expect(prefs.getInt('settings_ultra_dim'), 0);
    });
    testWidgets('displays Adjust Mode setting', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Adjust Mode'));
      expect(find.text('Adjust Mode'), findsOneWidget);
      expect(find.text('Auto Fit'), findsOneWidget);

      await tester.tap(find.text('Adjust Mode'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsOneWidget);
      expect(find.text('None'), findsOneWidget);
      expect(find.text('Auto Fit'), findsWidgets);
      expect(find.text('Auto Resize'), findsOneWidget);
      expect(tester.widget<MuxRow>(choiceRow('Auto Fit')).selected, isTrue);
      expect(tester.widget<MuxRow>(choiceRow('None')).selected, isFalse);
      expect(tester.widget<MuxRow>(choiceRow('Auto Resize')).selected, isFalse);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(choiceRow('Auto Resize'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('Auto Resize'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('settings_adjust_mode'), 'autoResize');
    });

    testWidgets('displays Language setting and opens the picker', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Language'));
      expect(find.text('Language'), findsOneWidget);
      // 初期値は 'system' なので説明付き表記が表示される
      expect(find.text('System (follow device)'), findsOneWidget);

      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();

      // 3択 MuxSheet
      expect(find.byType(MuxSheet), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('日本語'), findsOneWidget);
      expect(find.text('English'), findsOneWidget);
      expect(tester.widget<MuxRow>(choiceRow('System')).selected, isTrue);
      expect(tester.widget<MuxRow>(choiceRow('日本語')).selected, isFalse);
      expect(tester.widget<MuxRow>(choiceRow('English')).selected, isFalse);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(choiceRow('日本語'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('日本語'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('settings_language'), 'ja');
    });

    testWidgets('displays Keep Screen On toggle', (tester) async {
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Keep Screen On'));
      expect(find.text('Keep Screen On'), findsOneWidget);
    });

    testWidgets('Keep Screen On toggle is interactive', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Keep Screen On'));
      expect(toggleRow('Keep Screen On'), findsOneWidget);
      final tile = toggleSwitch('Keep Screen On');
      expect(tester.widget<MuxSwitch>(tile).value, isTrue); // 既定 ON

      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.widget<MuxSwitch>(tile).value, isFalse);
    });

    testWidgets('displays experimental Herdr caret position toggle', (
      tester,
    ) async {
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(
        tester,
        find.text('Experimental: Herdr caret position'),
      );
      expect(find.text('Experimental: Herdr caret position'), findsOneWidget);
    });

    testWidgets('experimental Herdr caret position toggle is interactive', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(
        tester,
        find.text('Experimental: Herdr caret position'),
      );
      expect(toggleRow('Experimental: Herdr caret position'), findsOneWidget);
      final tile = toggleSwitch('Experimental: Herdr caret position');
      expect(tester.widget<MuxSwitch>(tile).value, isFalse); // 既定 OFF

      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.widget<MuxSwitch>(tile).value, isTrue);
    });

    testWidgets('displays Screen Orientation setting and opens picker', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Screen Orientation'));
      expect(find.text('Screen Orientation'), findsOneWidget);

      await tester.tap(find.text('Screen Orientation'));
      await tester.pumpAndSettle();
      // 背景の現在値サブタイトルとシート内の両方に現れ得るため findsWidgets
      expect(find.byType(MuxSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MuxSheet),
          matching: find.byType(MuxRow),
        ),
        findsNWidgets(3),
      );
      expect(find.text('Portrait'), findsWidgets);
      expect(find.text('Landscape'), findsOneWidget);
      expect(find.text('Auto (follow device)'), findsWidgets);
      expect(tester.widget<MuxRow>(choiceRow('Portrait')).selected, isTrue);
      expect(tester.widget<MuxRow>(choiceRow('Landscape')).selected, isFalse);
      expect(
        tester.widget<MuxRow>(choiceRow('Auto (follow device)')).selected,
        isFalse,
      );
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(choiceRow('Landscape'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('Landscape'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('settings_screen_orientation'), 'landscape');
    });

    testWidgets('displays Max Refresh Rate setting and opens picker', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await buildSettingsApp(tester);
      await openCategory(tester, 'Display');

      await scrollUntilFound(tester, find.text('Max Refresh Rate'));
      expect(find.text('Max Refresh Rate'), findsOneWidget);

      await tester.tap(find.text('Max Refresh Rate'));
      await tester.pumpAndSettle();
      // 背景の現在値サブタイトルとシート内の両方に現れ得るため findsWidgets
      expect(find.byType(MuxSheet), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(MuxSheet),
          matching: find.byType(MuxRow),
        ),
        findsNWidgets(4),
      );
      expect(find.text('Auto (system)'), findsWidgets);
      expect(find.text('120 Hz'), findsOneWidget);
      expect(
        tester.widget<MuxRow>(choiceRow('Auto (system)')).selected,
        isTrue,
      );
      expect(tester.widget<MuxRow>(choiceRow('120 Hz')).selected, isFalse);
      expect(find.byIcon(Icons.check_rounded), findsOneWidget);

      await tester.tap(choiceRow('120 Hz'));
      await tester.pumpAndSettle();

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('120 Hz'), findsOneWidget);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('settings_refresh_rate'), '120');
    });

    // R-T2: Display「画面」グループの存在 + 相対順回帰
    // inventory: TEST-SETTINGS-V2-RT2
    testWidgets('Screen group exists after Appearance/Terminal (R-T2)', (
      tester,
    ) async {
      // 全項目が収まる高さでスクロール不要にする
      await buildSettingsApp(tester, size: const Size(390, 1600));
      await openCategory(tester, 'Display');

      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('Terminal'), findsOneWidget);
      expect(find.text('Screen'), findsOneWidget);

      final dyAppearance = tester.getTopLeft(find.text('Appearance')).dy;
      final dyTerminal = tester.getTopLeft(find.text('Terminal')).dy;
      final dyScreen = tester.getTopLeft(find.text('Screen')).dy;
      expect(dyAppearance, lessThan(dyTerminal));
      expect(dyTerminal, lessThan(dyScreen));

      expect(find.text('Keep Screen On'), findsOneWidget);
      expect(find.text('Screen Orientation'), findsOneWidget);
      expect(find.text('Max Refresh Rate'), findsOneWidget);
    });

    // R-T3: 新グループ見出しが Semantics isHeader (SettingsSectionHeader) で描画される
    // inventory: TEST-SETTINGS-V2-RT3
    testWidgets('Screen group header is a semantics header (R-T3)', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      await buildSettingsApp(tester, size: const Size(390, 1600));
      await openCategory(tester, 'Display');

      final heading = find.descendant(
        of: find.byType(SettingsSectionHeader),
        matching: find.text('Screen'),
      );
      expect(tester.getSemantics(heading).flagsCollection.isHeader, isTrue);
      handle.dispose();
    });
  });
}
