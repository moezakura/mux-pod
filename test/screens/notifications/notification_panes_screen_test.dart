import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/navigation/current_tab_provider.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/providers/notification_panes_provider.dart';
import 'package:flutter_muxpod/screens/notifications/notification_panes_screen.dart';
import 'package:flutter_muxpod/services/tmux/tmux_models.dart';
import 'package:flutter_muxpod/widgets/mux_badge.dart';

class _FakeAlertPanesNotifier extends AlertPanesNotifier {
  _FakeAlertPanesNotifier(this.initial);

  final List<AlertPane> initial;

  @override
  AlertPanesState build() => AlertPanesState(alertPanes: initial);

  @override
  Future<void> refresh() async {}
}

AlertPane _alert({required String session, required TmuxWindowFlag flag}) {
  return AlertPane(
    connectionId: 'c1',
    connectionName: 'conn',
    host: 'example.test',
    sessionName: session,
    windowIndex: 0,
    windowName: 'editor',
    flags: {flag},
    paneId: '%0',
    paneIndex: 0,
  );
}

Future<void> _pumpScreen(
  WidgetTester tester,
  List<AlertPane> alerts, {
  Size? size,
  double textScale = 1.0,
}) async {
  if (size != null) {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
  }
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        alertPanesProvider.overrideWith(() => _FakeAlertPanesNotifier(alerts)),
      ],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const NotificationPanesScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

class _LoadingConnections extends ConnectionsNotifier {
  @override
  ConnectionsState build() => const ConnectionsState(isLoading: true);

  void finish() => state = const ConnectionsState();
}

class _ChangingAlerts extends AlertPanesNotifier {
  int scans = 0;

  @override
  Future<void> refresh() async {
    state = AlertPanesState(
      alertPanes: [
        _alert(session: 'session-${++scans}', flag: TmuxWindowFlag.bell),
      ],
    );
  }
}

void main() {
  testWidgets('Alerts waits for saved servers and reloads on each visit', (
    tester,
  ) async {
    final connections = _LoadingConnections();
    final alerts = _ChangingAlerts();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          connectionsProvider.overrideWith(() => connections),
          alertPanesProvider.overrideWith(() => alerts),
        ],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: NotificationPanesScreen(),
        ),
      ),
    );
    final tabs = ProviderScope.containerOf(
      tester.element(find.byType(NotificationPanesScreen)),
    ).read(currentTabProvider.notifier);
    expect(alerts.scans, 0);
    tabs.setTab(3);
    await tester.pump();
    expect(alerts.scans, 0);
    connections.finish();
    await tester.pumpAndSettle();
    expect(find.text('conn: session-1'), findsOneWidget);
    tabs.setTab(2);
    await tester.pump();
    tabs.setTab(3);
    await tester.pumpAndSettle();
    expect(find.text('conn: session-2'), findsOneWidget);
  });
  testWidgets('filters alerts by flag and shows status dots', (tester) async {
    await _pumpScreen(tester, [
      _alert(session: 'bell-session', flag: TmuxWindowFlag.bell),
      _alert(session: 'activity-session', flag: TmuxWindowFlag.activity),
    ]);

    expect(find.text('conn: bell-session'), findsOneWidget);
    expect(find.text('conn: activity-session'), findsOneWidget);
    expect(find.byType(MuxStatusDot), findsNWidgets(2));

    await tester.tap(find.text('Activity').last);
    await tester.pumpAndSettle();

    expect(find.text('conn: activity-session'), findsOneWidget);
    expect(find.text('conn: bell-session'), findsNothing);
  });

  testWidgets('alerts stay usable at 320px and 2x text scale', (tester) async {
    await _pumpScreen(
      tester,
      [_alert(session: 'bell-session', flag: TmuxWindowFlag.bell)],
      size: const Size(320, 568),
      textScale: 2.0,
    );

    expect(tester.takeException(), isNull);
    expect(find.text('conn: bell-session'), findsOneWidget);
    expect(find.text('Bell'), findsWidgets);
  });

  testWidgets('filter chips expose button semantics with counts', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    try {
      await _pumpScreen(tester, [
        _alert(session: 'bell-session', flag: TmuxWindowFlag.bell),
        _alert(session: 'activity-session', flag: TmuxWindowFlag.activity),
      ]);

      expect(
        tester.getSemantics(find.bySemanticsLabel('All, 2')),
        isSemantics(
          label: 'All, 2',
          isButton: true,
          isSelected: true,
          hasTapAction: true,
        ),
      );
    } finally {
      handle.dispose();
    }
  });

  testWidgets('shows the calm empty state when a filter has no alerts', (
    tester,
  ) async {
    await _pumpScreen(tester, [
      _alert(session: 'bell-session', flag: TmuxWindowFlag.bell),
    ]);

    await tester.tap(find.text('Silence').last);
    await tester.pumpAndSettle();

    expect(find.text('No alerts'), findsOneWidget);
    expect(find.text('All panes are quiet'), findsOneWidget);
  });
}
