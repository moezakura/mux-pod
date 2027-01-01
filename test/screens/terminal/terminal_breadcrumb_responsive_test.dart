import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/ssh_provider.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_breadcrumb.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_overlays.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_terminal_model.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart'
    show SshConnectionState;
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';

Widget _wrap(Widget child, {double width = 320, double textScale = 2}) =>
    MaterialApp(
      locale: const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      theme: ThemeData(extensions: const [MuxTokens.light]),
      builder: (context, appChild) => MediaQuery(
        data: MediaQuery.of(context).copyWith(
          size: Size(width, 640),
          textScaler: TextScaler.linear(textScale),
        ),
        child: appChild!,
      ),
      home: Scaffold(
        body: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(width: width, child: child),
        ),
      ),
    );

void main() {
  testWidgets('narrow large-text header keeps the pane selector and arrow', (
    tester,
  ) async {
    final latency = ValueNotifier<int>(42);
    final countdown = ValueNotifier<int?>(null);
    var paneTaps = 0;
    addTearDown(latency.dispose);
    addTearDown(countdown.dispose);

    await tester.pumpWidget(
      _wrap(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TerminalBreadcrumbHeader(
              data: BreadcrumbData(
                session:
                    'workspace-with-a-very-long-name-that-crowds-the-actions',
                window: '/tmp/very/long/project/window/title',
                pane: 'Pane 0',
                onWindowTap: () {},
                onPaneTap: () => paneTaps++,
              ),
              mode: TerminalMode.normal,
              onExitToNormalMode: () {},
              isZoomed: false,
              effectiveZoom: 1,
              latencyNotifier: latency,
              sshState: const SshState(
                connectionState: SshConnectionState.connected,
              ),
              queuedCount: 0,
              onRetryNow: () {},
              reconnectCountdown: countdown,
              reconnectIndicatorKey: GlobalKey(),
              onToggleReconnectPanel: () {},
              canSendSpecialKey: true,
              onFileBrowser: () {},
              onMenuOpen: () {},
              onSettingsOpen: () {},
              onPaneSwitcherTap: () {},
            ),
          ],
        ),
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('Pane 0'), findsOneWidget);
    final paneItem = find.ancestor(
      of: find.text('Pane 0'),
      matching: find.byType(BreadcrumbItem),
    );
    expect(paneItem, findsOneWidget);
    expect(
      find.descendant(
        of: paneItem,
        matching: find.byIcon(Icons.expand_more_rounded),
      ),
      findsOneWidget,
    );
    final paneRect = tester.getRect(paneItem);
    expect(paneRect.width, greaterThanOrEqualTo(MuxSizes.ctlH));
    expect(paneRect.height, greaterThanOrEqualTo(MuxSizes.ctlH));
    final folderRect = tester.getRect(find.byIcon(Icons.folder_outlined));
    expect(folderRect.left, greaterThanOrEqualTo(0));
    expect(folderRect.right, lessThanOrEqualTo(320));
    expect(paneRect.right, lessThanOrEqualTo(folderRect.left));
    final settingsRect = tester.getRect(find.byIcon(Icons.settings));
    final moreRect = tester.getRect(find.byIcon(Icons.more_horiz));
    expect(settingsRect.left, greaterThanOrEqualTo(0));
    expect(settingsRect.right, lessThanOrEqualTo(320));
    expect(moreRect.left, greaterThanOrEqualTo(0));
    expect(moreRect.right, lessThanOrEqualTo(320));
    final titleRect = tester.getRect(
      find.text('workspace-with-a-very-long-name-that-crowds-the-actions'),
    );
    expect(titleRect.right, lessThanOrEqualTo(settingsRect.left));
    final arrows = find.byIcon(Icons.expand_more_rounded);
    expect(arrows, findsWidgets);
    for (var i = 0; i < arrows.evaluate().length; i++) {
      final arrow = tester.getRect(arrows.at(i));
      expect(arrow.left, greaterThanOrEqualTo(0));
      expect(arrow.right, lessThanOrEqualTo(320));
    }
    await tester.tap(find.text('Pane 0'));
    await tester.pump();
    expect(paneTaps, 1);
  });

  testWidgets(
    'disconnected queued indicator fits 390dp and keeps pane selector',
    (tester) async {
      final latency = ValueNotifier<int>(42);
      final countdown = ValueNotifier<int?>(null);
      var retryTaps = 0;
      var paneTaps = 0;
      addTearDown(latency.dispose);
      addTearDown(countdown.dispose);

      await tester.pumpWidget(
        _wrap(
          TerminalBreadcrumbHeader(
            data: BreadcrumbData(
              session:
                  'workspace-with-a-very-long-name-that-crowds-the-actions',
              window: '/tmp/very/long/project/window/title',
              pane: 'Pane 0',
              onWindowTap: () {},
              onPaneTap: () => paneTaps++,
            ),
            mode: TerminalMode.normal,
            onExitToNormalMode: () {},
            isZoomed: false,
            effectiveZoom: 1,
            latencyNotifier: latency,
            sshState: const SshState(
              connectionState: SshConnectionState.disconnected,
            ),
            queuedCount: 3,
            onRetryNow: () => retryTaps++,
            reconnectCountdown: countdown,
            reconnectIndicatorKey: GlobalKey(),
            onToggleReconnectPanel: () {},
            canSendSpecialKey: true,
            onFileBrowser: () {},
            onMenuOpen: () {},
            onSettingsOpen: () {},
            onPaneSwitcherTap: () {},
          ),
          width: 390,
          textScale: 2,
        ),
      );
      await tester.pump();

      expect(tester.takeException(), isNull);
      for (final text in ['Disconnected', '3 chars', 'Retry']) {
        final finder = find.text(text);
        expect(finder, findsOneWidget);
        final rect = tester.getRect(finder);
        expect(rect.left, greaterThanOrEqualTo(0));
        expect(rect.right, lessThanOrEqualTo(390));
        expect(rect.width, greaterThan(0));
      }

      final retryRect = tester.getRect(
        find.ancestor(of: find.text('Retry'), matching: find.byType(MuxPress)),
      );
      expect(retryRect.width, greaterThanOrEqualTo(MuxSizes.ctlH));
      expect(retryRect.height, greaterThanOrEqualTo(MuxSizes.ctlH));

      final paneItem = find.ancestor(
        of: find.text('Pane 0'),
        matching: find.byType(BreadcrumbItem),
      );
      expect(paneItem, findsOneWidget);
      final paneRect = tester.getRect(paneItem);
      expect(paneRect.width, greaterThanOrEqualTo(MuxSizes.ctlH));
      expect(paneRect.right, lessThanOrEqualTo(390));
      expect(
        find.descendant(
          of: paneItem,
          matching: find.byIcon(Icons.expand_more_rounded),
        ),
        findsOneWidget,
      );

      await tester.tap(find.text('Retry'));
      await tester.pump();
      expect(retryTaps, 1);

      await tester.tap(find.text('Pane 0'));
      await tester.pump();
      expect(paneTaps, 1);
    },
  );

  testWidgets('disconnected queued indicator compacts at narrow phone width', (
    tester,
  ) async {
    final latency = ValueNotifier<int>(42);
    final countdown = ValueNotifier<int?>(null);
    addTearDown(latency.dispose);
    addTearDown(countdown.dispose);

    await tester.pumpWidget(
      _wrap(
        TerminalBreadcrumbHeader(
          data: BreadcrumbData(
            session: 'workspace',
            window: '/tmp/very/long/project/window/title',
            pane: 'Pane 0',
            onWindowTap: () {},
            onPaneTap: () {},
          ),
          mode: TerminalMode.normal,
          onExitToNormalMode: () {},
          isZoomed: false,
          effectiveZoom: 1,
          latencyNotifier: latency,
          sshState: const SshState(
            connectionState: SshConnectionState.disconnected,
          ),
          queuedCount: 3,
          onRetryNow: () {},
          reconnectCountdown: countdown,
          reconnectIndicatorKey: GlobalKey(),
          onToggleReconnectPanel: () {},
          canSendSpecialKey: true,
          onFileBrowser: () {},
          onMenuOpen: () {},
          onSettingsOpen: () {},
        ),
        width: 280,
        textScale: 2,
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    for (final text in ['Disconnected', '3 chars', 'Retry']) {
      expect(find.text(text), findsOneWidget);
    }
    final retryRect = tester.getRect(
      find.ancestor(of: find.text('Retry'), matching: find.byType(MuxPress)),
    );
    expect(retryRect.width, greaterThanOrEqualTo(MuxSizes.ctlH));
    final paneItem = find.ancestor(
      of: find.text('Pane 0'),
      matching: find.byType(BreadcrumbItem),
    );
    final paneRect = tester.getRect(paneItem);
    expect(paneRect.width, greaterThanOrEqualTo(MuxSizes.ctlH));
    expect(paneRect.right, lessThanOrEqualTo(280));
    expect(
      find.descendant(
        of: paneItem,
        matching: find.byIcon(Icons.expand_more_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('disconnected banner shows the backend label without overflow', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const DisconnectedBanner(backendLabel: 'tmux'),
        width: 320,
        textScale: 2,
      ),
    );
    await tester.pump();

    expect(tester.takeException(), isNull);
    expect(find.text('tmux'), findsOneWidget);
    expect(find.text('Not connected — viewing only'), findsOneWidget);
  });
}
