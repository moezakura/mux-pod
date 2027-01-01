import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/active_session_provider.dart';
import '../../providers/session_history_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_top_bar.dart';
import '../connections/connection_form_screen.dart';
import '../terminal/terminal_screen.dart';
import 'session_history_card.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = ref.watch(sessionHistoryProvider);
    final tokens = context.mux;
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: tokens.bg2,
      appBar: MuxTopBar(
        title: l10n.dashTitle,
        subtitle: l10n.dashSubtitle,
        actions: [
          MuxIconButton(
            icon: Icons.add,
            color: tokens.accentInk,
            tooltip: l10n.dashAddServer,
            onPressed: () => _addNewConnection(context),
          ),
        ],
      ),
      body: sessions.isEmpty
          ? _buildEmptyState(context)
          : ListView(
              padding: const EdgeInsets.only(bottom: 24),
              children: [
                MuxSection(
                  title: l10n.dashRecentSessions,
                  children: [
                    for (final session in sessions)
                      SessionHistoryCard(
                        session: session,
                        onTap: () => _navigateToTerminal(context, ref, session),
                        onRemove: () => _removeFromHistory(ref, session),
                      ),
                  ],
                ),
              ],
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    const padding = MuxSpacing.pagePad * 2;
    return LayoutBuilder(
      builder: (context, constraints) {
        final minHeight = constraints.maxHeight > padding
            ? constraints.maxHeight - padding
            : 0.0;
        return SingleChildScrollView(
          padding: const EdgeInsets.all(padding),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: minHeight),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.terminal_outlined, size: 40, color: tokens.t4),
                    const SizedBox(height: MuxSpacing.touchGap),
                    Text(
                      l10n.dashNoRecentSessions,
                      textAlign: TextAlign.center,
                      style: tokens.textTitle,
                    ),
                    const SizedBox(height: MuxSpacing.gapSm),
                    Text(
                      l10n.dashConnectToServerToStart,
                      textAlign: TextAlign.center,
                      style: tokens.textMeta,
                    ),
                    const SizedBox(height: MuxSpacing.pagePad + 4),
                    MuxButton(
                      label: l10n.dashAddServer,
                      icon: Icons.add,
                      variant: MuxButtonVariant.primary,
                      onPressed: () => _addNewConnection(context),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _navigateToTerminal(
    BuildContext context,
    WidgetRef ref,
    ActiveSession session,
  ) {
    ref
        .read(activeSessionsProvider.notifier)
        .touchSession(
          session.connectionId,
          session.sessionName,
          sessionId: session.sessionId,
        );

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TerminalScreen(
          connectionId: session.connectionId,
          sessionName: session.sessionName,
          sessionId: session.sessionId,
          lastWindowIndex: session.lastWindowIndex,
          lastPaneId: session.lastPaneId,
        ),
      ),
    );
  }

  void _removeFromHistory(WidgetRef ref, ActiveSession session) {
    ref
        .read(activeSessionsProvider.notifier)
        .removeSession(
          session.connectionId,
          session.sessionName,
          sessionId: session.sessionId,
        );
  }

  void _addNewConnection(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ConnectionFormScreen()),
    );
  }
}
