import 'package:flutter/material.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/screens/connections/connection_search_field.dart';
import 'package:flutter_muxpod/screens/connections/connections_screen.dart';
import 'package:flutter_muxpod/theme/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Servers extends ConnectionsNotifier {
  @override
  ConnectionsState build() => const ConnectionsState();
}

void main() {
  testWidgets('opening the search moves neither title nor buttons', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(720, 1600);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [connectionsProvider.overrideWith(_Servers.new)],
        child: MaterialApp(
          theme: AppTheme.dark,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const ConnectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final title = find.text('Connections');
    final before = tester.getRect(title);

    await tester.tap(find.byIcon(Icons.search));
    await tester.pumpAndSettle();

    expect(tester.getRect(title), before);
    final field = tester.getRect(find.byType(SearchField));
    expect(field.top, greaterThanOrEqualTo(before.bottom));
    expect(field.left, greaterThanOrEqualTo(0));
    expect(field.right, lessThanOrEqualTo(360));
    expect(tester.takeException(), isNull);
  });
}
