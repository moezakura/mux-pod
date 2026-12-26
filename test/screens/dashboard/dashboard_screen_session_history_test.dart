import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/active_session_provider.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/screens/dashboard/dashboard_screen.dart';
import 'package:flutter_muxpod/screens/dashboard/session_history_card.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_muxpod/widgets/mux_badge.dart';

class _EmptyConnectionsNotifier extends ConnectionsNotifier {
  @override
  ConnectionsState build() => ConnectionsState(connections: const []);
}

class _StaticActiveSessionsNotifier extends ActiveSessionsNotifier {
  _StaticActiveSessionsNotifier(this.session);

  final ActiveSession session;

  @override
  ActiveSessionsState build() => ActiveSessionsState(sessions: [session]);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues(const {});
    addTearDown(() => SecureStorageService.setTestValues(null));
  });

  ActiveSession session() => ActiveSession(
    connectionId: 'conn-1',
    connectionName: 'Prod',
    host: 'prod.example.com',
    sessionName: 'main',
    windowCount: 2,
    connectedAt: DateTime.now().subtract(const Duration(minutes: 10)),
    lastAccessedAt: DateTime.now().subtract(const Duration(minutes: 5)),
    isAttached: true,
    lastWindowIndex: 1,
    lastPaneId: '%1',
  );

  Future<void> pumpDashboard(WidgetTester tester, ActiveSession value) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionsProvider.overrideWith(_EmptyConnectionsNotifier.new),
          activeSessionsProvider.overrideWith(
            () => _StaticActiveSessionsNotifier(value),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DashboardScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpSessionCard(
    WidgetTester tester,
    ActiveSession value, {
    required double textScale,
    double width = 390,
  }) async {
    tester.view.physicalSize = Size(width, 844);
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
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: TextScaler.linear(textScale)),
            child: child!,
          ),
          home: Scaffold(
            body: SessionHistoryCard(
              session: value,
              onTap: () {},
              onRemove: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets(
    'recent session row keeps title hierarchy and compact time/window metadata',
    (tester) async {
      await pumpDashboard(tester, session());

      expect(tester.takeException(), isNull);
      expect(find.text('Prod: main'), findsOneWidget);
      expect(
        tester.widget<Text>(find.text('Prod: main')).style?.fontWeight,
        FontWeight.w600,
      );
      expect(find.text('prod.example.com'), findsOneWidget);
      expect(find.text('5 minutes ago'), findsOneWidget);
      expect(find.text('2 windows · W1'), findsOneWidget);
      expect(find.text('Attached'), findsNothing);

      final dot = tester.widget<MuxStatusDot>(find.byType(MuxStatusDot));
      expect(dot.tone, MuxTone.ok);
      expect(dot.semanticLabel, 'Attached');
    },
  );

  testWidgets('recent session row stays within narrow large-text viewport', (
    tester,
  ) async {
    final value = ActiveSession(
      connectionId: 'conn-1',
      connectionName: 'Production EU West Server',
      host: 'very-long-hostname.prod.example.com',
      sessionName: 'long-running-session-name',
      windowCount: 12,
      connectedAt: DateTime.now().subtract(const Duration(days: 21)),
      lastAccessedAt: DateTime.now().subtract(const Duration(hours: 3)),
      isAttached: false,
      lastWindowIndex: 11,
      lastPaneId: '%99',
    );

    await pumpSessionCard(tester, value, textScale: 1.6);

    expect(tester.takeException(), isNull);
    expect(find.text('3 hours ago'), findsOneWidget);
    expect(find.text('12 windows · W11'), findsOneWidget);
    final dot = tester.widget<MuxStatusDot>(find.byType(MuxStatusDot));
    expect(dot.tone, MuxTone.muted);
    expect(dot.semanticLabel, 'Detached');
  });

  testWidgets('recent session row stays within 320px at 2x text scale', (
    tester,
  ) async {
    final value = ActiveSession(
      connectionId: 'conn-1',
      connectionName: 'Production EU West Server',
      host: 'very-long-hostname.prod.example.com',
      sessionName: 'long-running-session-name',
      windowCount: 12,
      connectedAt: DateTime.now().subtract(const Duration(days: 21)),
      lastAccessedAt: DateTime.now().subtract(const Duration(hours: 3)),
      isAttached: false,
      lastWindowIndex: 11,
      lastPaneId: '%99',
    );

    await pumpSessionCard(tester, value, textScale: 2.0, width: 320);

    expect(tester.takeException(), isNull);
    expect(find.text('3 hours ago'), findsOneWidget);
    expect(find.text('12 windows · W11'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
  });
}
