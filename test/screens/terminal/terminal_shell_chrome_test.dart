import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_muxpod/providers/connection.dart';
import 'package:flutter_muxpod/providers/ssh_provider.dart';
import 'package:flutter_muxpod/providers/tmux_provider.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';
import 'package:flutter_muxpod/screens/settings/settings_screen.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_screen.dart';
import 'package:flutter_muxpod/screens/terminal/widgets/ansi_text_view.dart';
import 'package:flutter_muxpod/widgets/multiplexer_tiles.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';

import '../../helpers/fake_ssh_notifier.dart';
import '../../helpers/terminal_parity_pump.dart';
import '../../helpers/terminal_test_scaffold.dart';
import 'helpers/herdr_test_helpers.dart';
import 'helpers/terminal_mux_sheet_pumps.dart';

class _DelayedSetup extends FakeSshNotifier {
  final gate = Completer<void>();
  bool recovering = false;

  @override
  Future<void> connectWithoutShell(
    Connection connection,
    SshConnectOptions options,
  ) async {
    if (connectWithoutShellCalls > 0) {
      recovering = true;
      state = state.copyWith(connectionState: SshConnectionState.connecting);
      await gate.future;
    }
    await super.connectWithoutShell(connection, options);
  }
}

void main() {
  group('Terminal shell chrome (Phase 3)', () {
    testWidgets('title tap opens the tmux Pane switcher and selects panes', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await tester.tap(find.text('mysession'));
      await pumpMuxSheetOpen(tester);

      expect(find.text('This pane'), findsOneWidget);
      expect(find.text('This window'), findsOneWidget);
      expect(find.text('Select Session'), findsWidgets);
      expect(
        find.byKey(const ValueKey('terminal-pane-layout-%0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('pane-switcher-pane-%1')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('pane-switcher-window-0')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('pane-switcher-session-other')),
        findsOneWidget,
      );

      final paneRow = find.byKey(const ValueKey('pane-switcher-pane-%1'));
      await tester.ensureVisible(paneRow);
      await tester.pump();
      await tester.tap(paneRow);
      await pumpMuxSheetClosed(tester);

      expect(
        client.execCommands.any(
          (c) => c.contains('select-pane') && c.contains('%1'),
        ),
        isTrue,
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      expect(container.read(tmuxProvider).activePaneId, '%1');
    });

    testWidgets('Pane switcher selects a window', (tester) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      await tester.tap(find.text('mysession'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.byKey(const ValueKey('pane-switcher-window-0')));
      await pumpMuxSheetClosed(tester);
      expect(
        client.execCommands.any(
          (c) => c.contains('select-window') && c.contains('mysession'),
        ),
        isTrue,
      );
    });

    testWidgets('Pane switcher selects a session', (tester) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      await tester.tap(find.text('mysession'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(
        find.byKey(const ValueKey('pane-switcher-session-other')),
      );
      await pumpMuxSheetClosed(tester);
      await tester.pump(const Duration(milliseconds: 100));
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      expect(container.read(tmuxProvider).activeSessionName, 'other');
      expect(client.execCommands.any((c) => c.contains('select-pane')), isTrue);
    });

    testWidgets('herdr title tap opens the visual pane selector', (
      tester,
    ) async {
      await pumpHerdrTerminal(tester);

      await tester.tap(find.text('lab-ws1'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.text('Select Pane'), findsOneWidget);
      expect(find.text('Select Session'), findsNothing);
      expect(find.byType(MultiplexerPaneTile), findsWidgets);
    });

    testWidgets('⋯ opens the Pane & tab sheet and Select Mode changes state', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await tester.tap(find.byIcon(Icons.more_horiz));
      await pumpMuxSheetOpen(tester);

      expect(find.text('This pane'), findsOneWidget);
      expect(find.text('This window'), findsOneWidget);
      expect(find.text('Select Pane'), findsOneWidget);
      expect(find.text('Select Window'), findsOneWidget);
      expect(find.text('Select Session'), findsOneWidget);
      expect(find.text('Normal Mode'), findsOneWidget);
      expect(find.text('Scroll Send Mode'), findsOneWidget);
      expect(find.text('Select Mode'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Disconnect'), findsOneWidget);
      expect(find.text('File Browser'), findsOneWidget);
      expect(find.text('New Window'), findsOneWidget);

      final selectMode = find.text('Select Mode');
      await tester.ensureVisible(selectMode);
      await tester.pump();
      await tester.tap(selectMode);
      await pumpMuxSheetClosed(tester);
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        tester.widget<AnsiTextView>(find.byType(AnsiTextView)).mode,
        TerminalMode.select,
      );
      expect(
        client.sendKeysCommands.any((c) => c.contains('copy-mode')),
        isTrue,
      );
    });

    testWidgets('blank long-press opens Terminal Actions and History enters '
        'select history', (tester) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      final center = tester.getCenter(
        find.byKey(const ValueKey('terminal-input-gesture')),
      );
      final gesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.up();
      await pumpMuxSheetOpen(tester);

      final sheet = find.byType(MuxSheet);
      Finder inSheet(String label) =>
          find.descendant(of: sheet, matching: find.text(label));
      expect(inSheet('bash'), findsOneWidget);
      expect(inSheet('shell · mysession'), findsOneWidget);
      expect(inSheet('Command History'), findsOneWidget);
      expect(inSheet('Home'), findsOneWidget);
      expect(inSheet('End'), findsOneWidget);
      expect(inSheet('PgUp'), findsOneWidget);
      expect(inSheet('PgDn'), findsOneWidget);
      expect(inSheet('File Browser'), findsOneWidget);
      expect(inSheet('Select Mode'), findsOneWidget);

      final history = find.text('Command History');
      await tester.ensureVisible(history);
      await tester.pump();
      await tester.tap(history);
      await pumpCloseThenOpen(tester);
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.text('Command History'), findsNothing);
      expect(
        tester.widget<AnsiTextView>(find.byType(AnsiTextView)).mode,
        TerminalMode.select,
      );
      expect(
        client.sendKeysCommands.any((c) => c.contains('copy-mode')),
        isTrue,
      );
      expect(
        client.execCommands.any(
          (c) => c.contains('capture-pane') && c.contains('-S -100000'),
        ),
        isTrue,
      );
    });

    testWidgets('long-press swipe does not open Terminal Actions', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      final center = tester.getCenter(
        find.byKey(const ValueKey('terminal-input-gesture')),
      );
      final gesture = await tester.startGesture(center);
      await tester.pump(const Duration(milliseconds: 600));
      await gesture.moveBy(const Offset(100, 0));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.byType(MuxSheet), findsNothing);
      expect(find.text('Command History'), findsNothing);
      expect(
        client.sendKeysCommands.any((c) => c.contains('-- Right')),
        isTrue,
      );
    });

    testWidgets(
      'settings gear opens Settings screen directly, not options sheet',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);

        await tester.tap(find.byIcon(Icons.settings));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(find.text('This pane'), findsNothing);
        expect(find.text('Terminal Options'), findsNothing);
      },
    );

    testWidgets(
      'returning from Settings verifies SSH and triggers auto-reconnect check',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final ssh = container.read(sshProvider.notifier) as FakeSshNotifier;

        await tester.tap(find.byIcon(Icons.settings));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(ssh.verifyOrReconnectCalls, 0);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        await tester.pump();

        expect(find.byType(TerminalScreen), findsOneWidget);
        expect(ssh.verifyOrReconnectCalls, 1);
      },
    );

    testWidgets('predictive back from Settings preserves the SSH client', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      final ssh = container.read(sshProvider.notifier) as FakeSshNotifier;
      final terminal = find.byType(TerminalScreen, skipOffstage: false);
      final originalState = tester.state(terminal);
      final setups = ssh.connectWithoutShellCalls;
      void expectPreserved() {
        expect(tester.state(terminal), same(originalState));
        expect(ssh.client, same(client));
        expect(ssh.connectWithoutShellCalls, setups);
        expect(container.read(sshProvider).isConnected, isTrue);
      }

      await tester.tap(find.byIcon(Icons.settings));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);

      Future<void> gesture(String method, [double? progress]) async {
        const channel = SystemChannels.backGesture;
        await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
          channel.name,
          channel.codec.encodeMethodCall(
            MethodCall(
              method,
              progress == null
                  ? null
                  : {
                      'touchOffset': [10.0, 200.0],
                      'progress': progress,
                      'swipeEdge': 0,
                    },
            ),
          ),
          null,
        );
        await tester.pump();
      }

      await gesture('startBackGesture', 0);
      await gesture('updateBackGestureProgress', 0.3);
      expectPreserved();
      await gesture('cancelBackGesture');
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expectPreserved();

      await gesture('startBackGesture', 0);
      await gesture('updateBackGestureProgress', 0.6);
      expectPreserved();
      await gesture('commitBackGesture');
      await tester.pumpAndSettle();
      expect(find.byType(TerminalScreen), findsOneWidget);
      expectPreserved();
    });

    testWidgets(
      'resumed polling does not reconnect over slow Settings recovery',
      (tester) async {
        final ssh = _DelayedSetup();
        await TerminalParityPump.pumpTerminalScreen(
          tester,
          sshNotifierFactory: (client) => ssh..client = client,
        );
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();
        await ssh.disconnect();
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        expect(ssh.recovering, isTrue);
        await tester.pump(const Duration(seconds: 2));
        final overlappingRetries = ssh.reconnectCalls;
        ssh.gate.complete();
        await tester.pumpAndSettle();
        expect(overlappingRetries, 0);
        expect(ssh.state.isConnected, isTrue);
      },
    );

    testWidgets(
      'returning from Settings while disconnected retries setup like Retry',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final ssh = container.read(sshProvider.notifier) as FakeSshNotifier;
        expect(ssh.state.isConnected, isTrue);
        final initialConnects = ssh.connectWithoutShellCalls;

        await ssh.disconnect();
        await tester.pump();
        expect(ssh.state.isConnected, isFalse);

        await tester.tap(find.byIcon(Icons.settings));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(TerminalScreen), findsOneWidget);
        expect(ssh.connectWithoutShellCalls, greaterThan(initialConnects));
        expect(ssh.state.isConnected, isTrue);
      },
    );

    testWidgets(
      'returning from Settings while stuck connecting retries setup like Retry',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final ssh = container.read(sshProvider.notifier) as FakeSshNotifier;
        final initialConnects = ssh.connectWithoutShellCalls;
        ssh.state = ssh.state.copyWith(
          connectionState: SshConnectionState.connecting,
          isReconnecting: false,
        );
        await tester.pump();
        expect(ssh.state.isConnected, isFalse);

        await tester.tap(find.byIcon(Icons.settings));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        expect(find.byType(TerminalScreen), findsOneWidget);
        expect(ssh.connectWithoutShellCalls, greaterThan(initialConnects));
        expect(ssh.state.isConnected, isTrue);
      },
    );

    testWidgets(
      'returning from Settings after app resume verifies SSH and triggers '
      'auto-reconnect check',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final ssh = container.read(sshProvider.notifier) as FakeSshNotifier;

        await tester.tap(find.byIcon(Icons.settings));
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        await tester.pump();
        expect(find.byType(SettingsScreen), findsOneWidget);
        expect(ssh.verifyOrReconnectCalls, 0);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(ssh.verifyOrReconnectCalls, 0);

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();

        expect(find.byType(TerminalScreen), findsOneWidget);
        expect(ssh.verifyOrReconnectCalls, 1);
      },
    );

    testWidgets('slim top bar hides subtitle, status and actions for keyboard '
        'inset', (tester) async {
      await TerminalTestScaffold.pumpTerminalScreen(tester);

      expect(find.text('mysession'), findsOneWidget);
      expect(find.text('shell · Pane 0'), findsNothing);
      expect(find.text('shell'), findsOneWidget);
      expect(find.text('Pane 0'), findsOneWidget);
      expect(find.byIcon(Icons.chevron_right_rounded), findsOneWidget);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.byIcon(Icons.more_horiz), findsOneWidget);
      expect(find.byIcon(Icons.settings), findsOneWidget);

      tester.view.viewInsets = const FakeViewPadding(bottom: 120);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 16));

      expect(find.text('mysession'), findsOneWidget);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.text('shell · Pane 0'), findsNothing);
      expect(find.text('shell'), findsNothing);
      expect(find.text('Pane 0'), findsNothing);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
    });

    testWidgets('slim top bar hides subtitle, status and actions on a short '
        'viewport', (tester) async {
      await TerminalTestScaffold.pumpTerminalScreen(tester);

      tester.view.physicalSize = const Size(1080, 500);
      await tester.pump();

      expect(find.text('mysession'), findsOneWidget);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.text('shell · Pane 0'), findsNothing);
      expect(find.text('shell'), findsNothing);
      expect(find.text('Pane 0'), findsNothing);
      expect(find.byIcon(Icons.more_horiz), findsNothing);
      expect(find.byIcon(Icons.settings), findsNothing);
    });
  });
}
