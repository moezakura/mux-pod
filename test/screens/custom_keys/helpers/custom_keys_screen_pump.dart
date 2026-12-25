import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/custom_keys_provider.dart';
import 'package:flutter_muxpod/screens/custom_keys/custom_keys_screen.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';

// P5: CustomKeysScreen テストの pump ヘルパー（main() なし）。

Future<void> pumpScreen(
  WidgetTester tester,
  ProviderContainer container, {
  Size size = const Size(1080, 1920),
  TextScaler? textScaler,
}) async {
  // Tall viewport so every strip (including the bottom shelf) is laid out
  // and hittable without scrolling.
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: textScaler == null
            ? null
            : (context, child) => MediaQuery(
                data: MediaQuery.of(context).copyWith(textScaler: textScaler),
                child: child!,
              ),
        home: const CustomKeysScreen(),
      ),
    ),
  );
  // Flush the async SharedPreferences load.
  await tester.pump();
}

Future<void> enterField(WidgetTester tester, Key key, String text) async {
  await tester.enterText(
    find.descendant(of: find.byKey(key), matching: find.byType(TextField)),
    text,
  );
}

Future<void> addButton(
  WidgetTester tester,
  String label,
  String stepValue,
) async {
  await tester.tap(find.text('Add button'));
  await tester.pumpAndSettle();
  await enterField(tester, const Key('label-field'), label);
  await enterField(tester, const Key('step-value-0'), stepValue);
  await tester.tap(find.widgetWithText(MuxButton, 'Save'));
  await tester.pumpAndSettle();
}

/// Long-press a chip to start the drag, move to [to]'s centre and release.
Future<void> dragChip(WidgetTester tester, Finder from, Finder to) async {
  final gesture = await tester.startGesture(tester.getCenter(from));
  await tester.pump(const Duration(milliseconds: 600));
  await gesture.moveTo(tester.getCenter(to));
  await tester.pump();
  await gesture.up();
  await tester.pumpAndSettle();
}

String tokenOf(ProviderContainer container, String label) {
  final s = container.read(customKeysProvider);
  final b = s.buttons.firstWhere((b) => b.label == label);
  return 'ck:${b.id.substring(3)}';
}
