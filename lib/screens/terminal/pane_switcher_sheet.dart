import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/tmux_provider.dart';
import '../../services/tmux/tmux_to_domain.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import 'selector_launch.dart';
import 'tmux_pane_label.dart';

Future<void> showPaneSwitcherTap(
  BuildContext context,
  SelectorLaunchActions actions,
  TmuxState tmuxState,
) async {
  try {
    await showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.large,
      builder: (sheetContext, controller) {
        final l10n = sheetContext.l10n;
        final tokens = sheetContext.mux;
        final session = tmuxState.activeSession;
        final window = tmuxState.activeWindow;
        final domainWindow = window?.toDomain();
        final activePane = tmuxState.activePane;
        final activePaneId = tmuxState.activePaneId;

        void closeThenSelect(VoidCallback action) {
          controller.close();
          Future<void>.delayed(Duration.zero, () {
            if (actions.isSafe()) action();
          });
        }

        void closeThenOpen(VoidCallback action) {
          controller.close();
          Future<void>.delayed(const Duration(milliseconds: 200), () {
            if (actions.isSafe()) action();
          });
        }

        final paneRows = <Widget>[
          if (domainWindow != null)
            for (final pane in domainWindow.panes)
              MuxRow(
                key: ValueKey('pane-switcher-pane-${pane.id}'),
                leading: const Icon(Icons.terminal),
                title: tmuxPaneLabelFor(tmuxState, pane.id, l10n),
                subtitle: tmuxPaneSubtitleFor(tmuxState, pane),
                minHeight: 44,
                selected: pane.id == activePaneId,
                trailing: pane.id == activePaneId
                    ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                    : null,
                onTap: () =>
                    closeThenSelect(() => actions.onSelectPane(pane.id)),
              ),
          if (actions.canResize && window != null)
            MuxRow(
              leading: const Icon(Icons.open_in_full),
              title: l10n.termResizePane,
              onTap: () => closeThenOpen(
                () => showResizePaneChooserTap(context, actions, tmuxState),
              ),
            ),
          if (actions.canClose && activePane != null && window != null)
            MuxRow(
              leading: const Icon(Icons.close),
              title: l10n.muxClosePane,
              destructive: true,
              onTap: () => closeThenOpen(() {
                actions.onConfirmKillPane(
                  paneId: activePane.id,
                  paneTitle: tmuxPaneLabelFor(tmuxState, activePane.id, l10n),
                  isLastPane: window.panes.length == 1,
                  isLastWindow: session?.windows.length == 1,
                );
              }),
            ),
        ];

        final windowRows = <Widget>[
          if (session != null)
            for (final tmuxWindow in session.windows)
              MuxRow(
                key: ValueKey('pane-switcher-window-${tmuxWindow.index}'),
                leading: const Icon(Icons.tab),
                title: tmuxWindow.name,
                subtitle: l10n.muxWindowCount(tmuxWindow.paneCount),
                selected: tmuxWindow.index == tmuxState.activeWindowIndex,
                trailing: tmuxWindow.index == tmuxState.activeWindowIndex
                    ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                    : null,
                onTap: () => closeThenSelect(
                  () => actions.onSelectWindow(session.name, tmuxWindow.index),
                ),
              ),
          if (actions.canResize && session != null)
            MuxRow(
              leading: const Icon(Icons.open_in_full),
              title: l10n.termResizeWindow,
              onTap: () => closeThenOpen(
                () => showResizeWindowChooserTap(context, actions, tmuxState),
              ),
            ),
          if (actions.canRename && session != null && window != null)
            MuxRow(
              leading: const Icon(Icons.drive_file_rename_outline),
              title: l10n.muxRenameWindow,
              onTap: () =>
                  closeThenOpen(() => actions.onRenameWindow(session, window)),
            ),
          if (actions.canClose && session != null && window != null)
            MuxRow(
              leading: const Icon(Icons.close),
              title: l10n.muxCloseWindow,
              destructive: true,
              onTap: () => closeThenOpen(() {
                actions.onConfirmKillWindow(
                  sessionName: session.name,
                  windowIndex: window.index,
                  windowName: window.name,
                  isLastWindow: session.windows.length == 1,
                );
              }),
            ),
          if (actions.canTabCrud && session != null)
            MuxRow(
              leading: const Icon(Icons.add),
              title: l10n.termNewWindow,
              onTap: () => closeThenOpen(() => actions.onCreateWindow(session)),
            ),
        ];

        final sessionRows = <Widget>[
          for (final tmuxSession in tmuxState.sessions)
            MuxRow(
              key: ValueKey('pane-switcher-session-${tmuxSession.name}'),
              leading: const Icon(Icons.folder_outlined),
              title: tmuxSession.name,
              subtitle: l10n.muxWindowCount(tmuxSession.windows.length),
              selected: tmuxSession.name == tmuxState.activeSessionName,
              trailing: tmuxSession.name == tmuxState.activeSessionName
                  ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                  : null,
              onTap: () => closeThenSelect(
                () => actions.onSelectSession(tmuxSession.name),
              ),
            ),
          MuxRow(
            leading: const Icon(Icons.list),
            title: l10n.termSelectSession,
            showChevron: true,
            onTap: () => closeThenOpen(
              () => showSessionSelectorTap(context, actions, tmuxState),
            ),
          ),
        ];

        final paneTitle = activePane == null
            ? l10n.termSelectPane
            : tmuxPaneLabelFor(tmuxState, activePane.id, l10n);
        final subtitleParts = [
          if (window != null && window.name.isNotEmpty) window.name,
          if (tmuxState.activeSessionName != null &&
              tmuxState.activeSessionName!.isNotEmpty)
            tmuxState.activeSessionName!,
        ];

        return MuxSheet(
          title: paneTitle,
          subtitle: subtitleParts.isEmpty ? null : subtitleParts.join(' · '),
          leadingIcon: Icons.terminal,
          doneLabel: l10n.termDone,
          onDone: () => controller.close(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (domainWindow != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: buildPaneLayoutVisualizer(
                    domainWindow,
                    activePaneId,
                    (paneId) =>
                        closeThenSelect(() => actions.onSelectPane(paneId)),
                    actions.canSplitPane
                        ? (paneId, direction) => closeThenSelect(
                            () => actions.onSplitPane(paneId, direction),
                          )
                        : null,
                  ),
                ),
              if (paneRows.isNotEmpty)
                MuxSection(title: l10n.termThisPane, children: paneRows),
              if (windowRows.isNotEmpty)
                MuxSection(title: l10n.termThisWindow, children: windowRows),
              if (sessionRows.isNotEmpty)
                MuxSection(
                  title: l10n.termSelectSession,
                  children: sessionRows,
                ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  } finally {
    if (actions.isSafe()) actions.onSheetClosed();
  }
}
