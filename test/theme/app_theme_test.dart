import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';

void main() {
  test('dark: secondaryContainer は primary と別トーン（track が視認できる）', () {
    final scheme = AppTheme.dark.colorScheme;
    final tokens = MuxTokens.dark;

    expect(scheme.primary, tokens.accent);
    expect(scheme.secondary, tokens.accent);
    expect(scheme.secondaryContainer, tokens.accentTint);
    expect(
      scheme.secondaryContainer,
      isNot(scheme.primary),
      reason:
          'secondaryContainer が primary と同色だと LinearProgressIndicator '
          'の track と indicator が区別できず進捗が見えない',
    );
    expect(scheme.secondaryContainer.a, lessThan(1));
  });

  test('light: secondaryContainer は primary と別トーン（track が視認できる）', () {
    final scheme = AppTheme.light.colorScheme;
    final tokens = MuxTokens.light;

    expect(scheme.primary, tokens.accent);
    expect(scheme.secondary, tokens.accent);
    expect(scheme.secondaryContainer, tokens.accentTint);
    expect(
      scheme.secondaryContainer,
      isNot(scheme.primary),
      reason:
          'secondaryContainer が primary と同色だと LinearProgressIndicator '
          'の track と indicator が区別できず進捗が見えない',
    );
    expect(scheme.secondaryContainer.a, lessThan(1));
  });

  testWidgets('LinearProgressIndicator の track 色が indicator と同色にならない', (
    tester,
  ) async {
    for (final theme in [AppTheme.dark, AppTheme.light]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(body: LinearProgressIndicator(value: 0.3)),
        ),
      );
      final scheme = Theme.of(
        tester.element(find.byType(LinearProgressIndicator)),
      ).colorScheme;
      expect(scheme.secondaryContainer, isNot(scheme.primary));
    }
  });
}
