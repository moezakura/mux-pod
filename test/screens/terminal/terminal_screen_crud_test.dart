import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_muxpod/providers/ssh_provider.dart';
import 'package:flutter_muxpod/providers/tmux_provider.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_screen.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';
import 'package:flutter_muxpod/widgets/mux_text_field.dart';

import '../../helpers/fake_ssh_notifier.dart';
import '../../helpers/terminal_test_scaffold.dart';
import 'helpers/terminal_mux_sheet_pumps.dart';

void main() {
  group('TerminalScreen CRUD (G1-7c)', () {
    testWidgets('TERM-CRUD session creation is orchestrated during setup', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(
        tester,
        sessionName: 'created-by-screen',
      );

      final create = client.execCommands.indexWhere(
        (c) => c.contains('new-session') && c.contains('created-by-screen'),
      );
      expect(create, greaterThanOrEqualTo(0));
      expect(
        client.execCommands
            .skip(create + 1)
            .any((c) => c.contains('list-panes -a')),
        isTrue,
      );
    });

    testWidgets(
      'TERM-CRUD-001..002 creates a named window then refreshes tree',
      (tester) async {
        final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

        await tester.tap(find.text('shell'));
        await pumpMuxSheetOpen(tester);
        await tester.tap(
          find.descendant(
            of: find.byType(MuxSheet),
            matching: find.byTooltip('New Window'),
          ),
        );
        await pumpCloseThenOpen(tester);
        // .at(0)=Window Name, .at(1)=Command
        await tester.enterText(
          find.descendant(
            of: find.byType(MuxTextField).at(0),
            matching: find.byType(TextField),
          ),
          'build',
        );
        await tester.tap(find.text('Create'));
        await pumpMuxSheetClosed(tester);

        final create = client.execCommands.indexWhere(
          (c) => c.contains('new-window') && c.contains('build'),
        );
        expect(create, greaterThanOrEqualTo(0));
        expect(
          client.execCommands
              .skip(create + 1)
              .any((c) => c.contains('list-panes -a')),
          isTrue,
        );
      },
    );

    testWidgets('TERM-CRUD-001b creates a window and runs a command', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await tester.tap(find.text('shell'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(MuxSheet),
          matching: find.byTooltip('New Window'),
        ),
      );
      await pumpCloseThenOpen(tester);
      // .at(0)=Window Name, .at(1)=Command
      await tester.enterText(
        find.descendant(
          of: find.byType(MuxTextField).at(0),
          matching: find.byType(TextField),
        ),
        'deploy',
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(MuxTextField).at(1),
          matching: find.byType(TextField),
        ),
        'make deploy',
      );
      await tester.tap(find.text('Create'));
      await pumpMuxSheetClosed(tester);

      final create = client.execCommands.indexWhere(
        (c) => c.contains('new-window') && c.contains('deploy'),
      );
      expect(create, greaterThanOrEqualTo(0));

      // PaneWriter sends key input through the no-wait channel, not exec.
      final sendText = client.sendKeysCommands.indexWhere(
        (c) => c.contains('send-keys') && c.contains('make deploy'),
      );
      expect(sendText, greaterThanOrEqualTo(0));

      expect(
        client.sendKeysCommands
            .skip(sendText + 1)
            .any((c) => c.contains('send-keys') && c.contains('Enter')),
        isTrue,
      );
    });

    testWidgets('TERM-NAV-006 selects a pane and synchronizes tmux target', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await tester.tap(find.text('Pane 0'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.text('vim').last);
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

    testWidgets('TERM-CRUD-004..005 closes a pane only after confirmation', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await tester.tap(find.text('Pane 0'));
      await pumpMuxSheetOpen(tester);
      await tester.longPress(find.text('vim').last);
      await pumpCloseThenOpen(tester);
      expect(find.text('Close Pane?'), findsOneWidget);
      expect(client.execCommands.any((c) => c.contains('kill-pane')), isFalse);
      await tester.tap(find.text('Close'));
      await pumpMuxSheetClosed(tester);

      expect(
        client.execCommands.any(
          (c) => c.contains('kill-pane') && c.contains('%1'),
        ),
        isTrue,
      );
    });

    testWidgets('TERM-CRUD-008..009 renames a window through its action menu', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      await tester.tap(find.text('shell'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.byIcon(Icons.more_vert));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.text('Rename Window'));
      await pumpCloseThenOpen(tester);
      await tester.enterText(
        find.descendant(
          of: find.byType(MuxTextField),
          matching: find.byType(TextField),
        ),
        'renamed',
      );
      await tester.tap(find.text('Rename'));
      await pumpMuxSheetClosed(tester);
      expect(
        client.execCommands.any(
          (c) => c.contains('rename-window') && c.contains('renamed'),
        ),
        isTrue,
      );
    });

    testWidgets('TERM-CRUD-006..007 closes a window only after confirmation', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      await tester.tap(find.text('shell'));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.byIcon(Icons.more_vert));
      await pumpMuxSheetOpen(tester);
      await tester.tap(find.text('Close Window'));
      await pumpCloseThenOpen(tester);
      expect(find.text('Close Window?'), findsOneWidget);
      expect(
        client.execCommands.any((c) => c.contains('kill-window')),
        isFalse,
      );
      await tester.tap(find.text('Close'));
      await pumpMuxSheetClosed(tester);
      expect(client.execCommands.any((c) => c.contains('kill-window')), isTrue);
    });

    testWidgets('selecting another session updates active session', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);

      await openSessionSelectorViaPaneTabSheet(tester);

      await tester.tap(find.text('other'));
      await pumpMuxSheetClosed(tester);

      expect(client.execCommands.any((c) => c.contains('select-pane')), isTrue);

      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      final tmux = container.read(tmuxProvider);
      expect(tmux.activeSessionName, 'other');
    });

    testWidgets('session selection is a no-op when disconnected', (
      tester,
    ) async {
      final client = await TerminalTestScaffold.pumpTerminalScreen(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      final notifier = container.read(sshProvider.notifier) as FakeSshNotifier;
      await notifier.disconnect();

      await openSessionSelectorViaPaneTabSheet(tester);

      // The bottom sheet still opens, so 'other' is present.
      await tester.tap(find.text('other'));
      await pumpMuxSheetClosed(tester);

      expect(
        client.execCommands.any((c) => c.contains('select-pane')),
        isFalse,
      );
      expect(container.read(tmuxProvider).activeSessionName, 'mysession');
    });
  });
}
