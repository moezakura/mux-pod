import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/services/custom_keys/custom_key_button.dart';
import 'package:flutter_muxpod/widgets/special_keys_bar.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('DirectInput button opens and closes the keyboard', (
    tester,
  ) async {
    var enabled = false;
    final other = FocusNode();
    addTearDown(other.dispose);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) => Column(
              children: [
                // Something else already holds focus, as the terminal does.
                Focus(
                  focusNode: other,
                  autofocus: true,
                  child: const SizedBox(height: 1),
                ),
                const Spacer(),
                SpecialKeysBar(
                  onKeyPressed: (_) {},
                  onSpecialKeyPressed: (_) {},
                  rows: CustomKeyRows.defaultRows,
                  hapticFeedback: false,
                  directInputEnabled: enabled,
                  onDirectInputToggle: () => setState(() => enabled = !enabled),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.testTextInput.isVisible, isFalse);

    await tester.tap(find.byIcon(Icons.flash_off));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);
    expect(tester.testTextInput.isVisible, isTrue);

    await tester.ensureVisible(find.byIcon(Icons.flash_on));
    await tester.tap(find.byIcon(Icons.flash_on));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(tester.testTextInput.isVisible, isFalse);
  });
}
