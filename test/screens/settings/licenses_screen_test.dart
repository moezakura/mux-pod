import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/screens/settings/licenses_screen.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Stream<LicenseEntry> Function() licenseSource) => MaterialApp(
  theme: ThemeData(extensions: const [MuxTokens.dark]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  locale: const Locale('en'),
  home: LicensesScreen(licenseSource: licenseSource),
);

void main() {
  testWidgets('loading skeleton announces licenses loading', (tester) async {
    final handle = tester.ensureSemantics();
    final controller = StreamController<LicenseEntry>();
    addTearDown(controller.close);
    try {
      await tester.pumpWidget(_app(() => controller.stream));
      await tester.pump();
      expect(find.bySemanticsLabel('Loading licenses'), findsOneWidget);
    } finally {
      handle.dispose();
    }
  });

  testWidgets('registry error shows retry and reloads licenses', (
    tester,
  ) async {
    var calls = 0;
    Stream<LicenseEntry> source() {
      calls++;
      if (calls == 1) {
        return Stream<LicenseEntry>.error(StateError('boom'));
      }
      return Stream<LicenseEntry>.value(
        LicenseEntryWithLineBreaks(['alpha'], 'license text'),
      );
    }

    await tester.pumpWidget(_app(source));
    await tester.pumpAndSettle();
    expect(find.text("Couldn't load licenses"), findsOneWidget);
    expect(find.text('alpha'), findsNothing);

    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.text("Couldn't load licenses"), findsNothing);
    expect(find.text('alpha'), findsOneWidget);
  });
}
