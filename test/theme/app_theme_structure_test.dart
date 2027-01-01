import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/theme/terminal_colors.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final themedCases = <String, (ThemeData, MuxTokens)>{
    'dark': (AppTheme.dark, MuxTokens.dark),
    'light': (AppTheme.light, MuxTokens.light),
    'amoled': (AppTheme.amoled, MuxTokens.amoled),
  };

  test('MuxTokens extension is registered on AppTheme', () {
    for (final entry in themedCases.entries) {
      final (theme, tokens) = entry.value;
      expect(theme.extension<MuxTokens>(), tokens, reason: entry.key);
    }
  });

  testWidgets('context.mux resolves the tokens extension', (tester) async {
    for (final entry in themedCases.entries) {
      final (theme, tokens) = entry.value;
      MuxTokens? observed;
      await tester.pumpWidget(
        Theme(
          data: theme,
          child: Builder(
            builder: (context) {
              observed = context.mux;
              return const SizedBox();
            },
          ),
        ),
      );
      expect(observed, tokens, reason: entry.key);
    }
  });

  test('surface, canvas, divider and splash follow tokens', () {
    for (final entry in themedCases.entries) {
      final (theme, tokens) = entry.value;
      final reason = entry.key;
      expect(theme.scaffoldBackgroundColor, tokens.bg2, reason: reason);
      expect(theme.canvasColor, tokens.bg2, reason: reason);
      expect(theme.dividerColor, tokens.l1, reason: reason);
      expect(theme.splashFactory, NoSplash.splashFactory, reason: reason);
    }
  });

  test('colorScheme maps to tokens', () {
    for (final entry in themedCases.entries) {
      final (theme, tokens) = entry.value;
      final scheme = theme.colorScheme;
      final reason = entry.key;
      expect(scheme.primary, tokens.accent, reason: reason);
      expect(scheme.secondary, tokens.accent, reason: reason);
      expect(scheme.secondaryContainer, tokens.accentTint, reason: reason);
      expect(scheme.surface, tokens.bg3, reason: reason);
      expect(scheme.onSurface, tokens.t1, reason: reason);
      expect(scheme.outline, tokens.l2, reason: reason);
      expect(scheme.outlineVariant, tokens.l1, reason: reason);
      expect(scheme.error, tokens.bad, reason: reason);
    }
  });

  test(
    'component themes use zero elevation and transparent tint where set',
    () {
      for (final entry in themedCases.entries) {
        final (theme, _) = entry.value;
        final reason = entry.key;

        _expectZeroElevation('appBar', theme.appBarTheme.elevation, reason);
        _expectTransparentTint(
          'appBar',
          theme.appBarTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation('card', theme.cardTheme.elevation, reason);
        _expectTransparentTint(
          'card',
          theme.cardTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation('dialog', theme.dialogTheme.elevation, reason);
        _expectTransparentTint(
          'dialog',
          theme.dialogTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation(
          'bottomSheet',
          theme.bottomSheetTheme.elevation,
          reason,
        );
        _expectTransparentTint(
          'bottomSheet',
          theme.bottomSheetTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation(
          'popupMenu',
          theme.popupMenuTheme.elevation,
          reason,
        );
        _expectTransparentTint(
          'popupMenu',
          theme.popupMenuTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation(
          'floatingActionButton',
          theme.floatingActionButtonTheme.elevation,
          reason,
        );
        _expectZeroElevation(
          'navigationBar',
          theme.navigationBarTheme.elevation,
          reason,
        );
        _expectTransparentTint(
          'navigationBar',
          theme.navigationBarTheme.surfaceTintColor,
          reason,
        );
        _expectZeroElevation(
          'bottomNavigationBar',
          theme.bottomNavigationBarTheme.elevation,
          reason,
        );

        final buttonStyles = <String, ButtonStyle?>{
          'elevatedButton': theme.elevatedButtonTheme.style,
          'filledButton': theme.filledButtonTheme.style,
          'outlinedButton': theme.outlinedButtonTheme.style,
          'textButton': theme.textButtonTheme.style,
        };
        for (final button in buttonStyles.entries) {
          final style = button.value;
          _expectZeroElevation(
            button.key,
            style?.elevation?.resolve(const <WidgetState>{}),
            reason,
          );
          _expectTransparentTint(
            button.key,
            style?.surfaceTintColor?.resolve(const <WidgetState>{}),
            reason,
          );
        }
      }
    },
  );

  test('textTheme uses bundled Geist', () {
    for (final entry in themedCases.entries) {
      final (theme, _) = entry.value;
      final reason = entry.key;
      final textTheme = theme.textTheme;
      final styles = <TextStyle?>[
        textTheme.displayLarge,
        textTheme.displayMedium,
        textTheme.displaySmall,
        textTheme.headlineLarge,
        textTheme.headlineMedium,
        textTheme.headlineSmall,
        textTheme.titleLarge,
        textTheme.titleMedium,
        textTheme.titleSmall,
        textTheme.bodyLarge,
        textTheme.bodyMedium,
        textTheme.bodySmall,
        textTheme.labelLarge,
        textTheme.labelMedium,
        textTheme.labelSmall,
      ];
      final present = styles.whereType<TextStyle>().toList();
      expect(present, isNotEmpty, reason: reason);
      for (final style in present) {
        expect(style.fontFamily, 'Geist', reason: reason);
      }
    }
  });

  test('icon and input themes follow tokens', () {
    for (final entry in themedCases.entries) {
      final (theme, tokens) = entry.value;
      final reason = entry.key;
      expect(theme.iconTheme.color, tokens.t2, reason: reason);
      expect(theme.inputDecorationTheme.fillColor, tokens.bg1, reason: reason);
    }
  });

  test('default terminal themes map to tokens', () {
    expect(TerminalColors.darkTheme.background, MuxTokens.dark.bg3);
    expect(TerminalColors.darkTheme.foreground, MuxTokens.dark.t1);
    expect(TerminalColors.darkTheme.cursor, MuxTokens.dark.accent);

    expect(TerminalColors.lightTheme.background, MuxTokens.light.bg3);
    expect(TerminalColors.lightTheme.foreground, MuxTokens.light.t1);
    expect(TerminalColors.lightTheme.cursor, MuxTokens.light.accent);

    expect(TerminalColors.amoledTheme.background, MuxTokens.amoled.bg3);
    expect(TerminalColors.amoledTheme.background, const Color(0xFF000000));
    expect(TerminalColors.amoledTheme.foreground, MuxTokens.amoled.t1);
    expect(TerminalColors.amoledTheme.cursor, MuxTokens.amoled.accent);
    expect(TerminalColors.monokaiTheme.background, const Color(0xFF272822));
    expect(TerminalColors.draculaTheme.background, const Color(0xFF282A36));
  });
}

void _expectZeroElevation(String name, double? elevation, String reason) {
  if (elevation == null) return;
  expect(elevation, 0, reason: '$name elevation ($reason)');
}

void _expectTransparentTint(String name, Color? tint, String reason) {
  if (tint == null) return;
  expect(tint.a, 0, reason: '$name surfaceTintColor ($reason)');
}
