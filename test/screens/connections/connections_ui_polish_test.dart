import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/active_session_provider.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/screens/connections/connection_form_screen.dart';
import 'package:flutter_muxpod/screens/connections/connections_screen.dart';
import 'package:flutter_muxpod/services/backend/multiplexer_config.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_muxpod/widgets/mux_button.dart';

class _StaticConnectionsNotifier extends ConnectionsNotifier {
  _StaticConnectionsNotifier(this.connection);

  final Connection connection;

  @override
  ConnectionsState build() => ConnectionsState(connections: [connection]);
}

class _EmptyConnectionsNotifier extends ConnectionsNotifier {
  @override
  ConnectionsState build() => ConnectionsState(connections: const []);
}

class _EmptyActiveSessionsNotifier extends ActiveSessionsNotifier {
  @override
  ActiveSessionsState build() => const ActiveSessionsState();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues(const {});
    addTearDown(() => SecureStorageService.setTestValues(null));
  });

  testWidgets('search well shows search icon and typed clear affordance', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final connection = Connection(
      id: 'conn-1',
      name: 'Prod Server',
      host: 'prod.example.com',
      username: 'deploy',
      multiplexer: MultiplexerConfig.tmux(),
      createdAt: DateTime(2026),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionsProvider.overrideWith(
            () => _StaticConnectionsNotifier(connection),
          ),
          activeSessionsProvider.overrideWith(_EmptyActiveSessionsNotifier.new),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: ConnectionsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Search'));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.search), findsOneWidget);
    expect(find.text('Prod Server'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Prod');
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.clear), findsOneWidget);
    expect(find.text('Prod Server'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.clear));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Prod Server'), findsOneWidget);
  });

  testWidgets(
    'add connection form groups sections in sentence case at 390 dp',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectionsProvider.overrideWith(_EmptyConnectionsNotifier.new),
          ],
          child: const MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: ConnectionFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      Future<void> expectVisible(String text) async {
        await tester.scrollUntilVisible(
          find.text(text),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        expect(find.text(text), findsOneWidget);
        expect(find.text(text.toUpperCase()), findsNothing);
      }

      for (final text in [
        'Server',
        'Connection name',
        'Tmux',
        'Herdr',
        'Authentication',
        'Password',
        'Private Key',
        'Jump Host',
        'Keepalive',
      ]) {
        await expectVisible(text);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'form stacks action buttons without overflow at 320 dp and 2x text',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            connectionsProvider.overrideWith(_EmptyConnectionsNotifier.new),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) {
              final data = MediaQuery.of(context);
              return MediaQuery(
                data: data.copyWith(textScaler: const TextScaler.linear(2)),
                child: child!,
              );
            },
            home: const ConnectionFormScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final testRect = tester.getRect(
        find.widgetWithText(MuxButton, 'Test connection'),
      );
      final saveRect = tester.getRect(find.widgetWithText(MuxButton, 'Save'));
      expect(saveRect.top, greaterThanOrEqualTo(testRect.bottom));
      expect(tester.takeException(), isNull);
    },
  );
}
