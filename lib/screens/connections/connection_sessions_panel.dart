import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/backend/domain/multiplexer_backend.dart'
    show MultiplexerBackendKind;
import '../../services/backend/domain/multiplexer_session.dart'
    show MultiplexerSession;
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';

class ExpandedSessionsPanel extends StatelessWidget {
  final List<MultiplexerSession> sessions;
  final Map<String, int> liveWindowCounts;
  final bool isLoading;
  final String? sessionError;
  final MultiplexerBackendKind backendKind;
  final VoidCallback onReload;
  final VoidCallback onNewSession;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final void Function(String sessionName, String? sessionId) onSessionTap;
  final void Function(MultiplexerSession session) onKill;

  const ExpandedSessionsPanel({
    super.key,
    required this.sessions,
    required this.liveWindowCounts,
    required this.isLoading,
    required this.sessionError,
    required this.backendKind,
    required this.onReload,
    required this.onNewSession,
    required this.onEdit,
    required this.onDelete,
    required this.onSessionTap,
    required this.onKill,
  });

  bool get _isHerdr => backendKind == MultiplexerBackendKind.herdr;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.connActiveSessions,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.textSection,
                ),
              ),
              MuxIconButton(
                icon: Icons.refresh,
                tooltip: context.l10n.connReloadSessions,
                onPressed: isLoading ? null : onReload,
              ),
            ],
          ),
        ),
        if (isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Center(
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          )
        else if (sessionError != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              sessionError!,
              style: tokens.textMeta.copyWith(color: tokens.bad),
            ),
          )
        else if (sessions.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _isHerdr
                  ? context.l10n.connNoWorkspacesFound
                  : context.l10n.connNoSessionsFound,
              style: tokens.textMeta,
            ),
          )
        else
          MuxSection(
            showDivider: true,
            dividerIndent: 34,
            children: _buildSessionRows(),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: MuxButton(
            label: _isHerdr
                ? context.l10n.connNewWorkspace
                : context.l10n.connNewSession,
            icon: Icons.add,
            variant: MuxButtonVariant.primary,
            expanded: true,
            onPressed: onNewSession,
          ),
        ),
        Container(height: 1, color: tokens.l1),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: MuxButton(
                  label: context.l10n.connEdit,
                  icon: Icons.edit,
                  variant: MuxButtonVariant.quiet,
                  expanded: true,
                  onPressed: onEdit,
                ),
              ),
              const SizedBox(width: MuxSpacing.gapSm),
              Expanded(
                child: MuxButton(
                  label: context.l10n.connDelete,
                  icon: Icons.delete,
                  variant: MuxButtonVariant.danger,
                  expanded: true,
                  onPressed: onDelete,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSessionRows() {
    return sessions.map((session) {
      final windowCount =
          liveWindowCounts[session.id ?? session.name] ?? session.windowCount;
      return SessionRow(
        session: session,
        windowCount: windowCount,
        onTap: () => onSessionTap(session.name, session.id),
        onKill: isLoading ? null : () => onKill(session),
        isHerdr: _isHerdr,
      );
    }).toList();
  }
}

class SessionRow extends StatelessWidget {
  final MultiplexerSession session;
  final int windowCount;
  final VoidCallback onTap;
  final VoidCallback? onKill;
  final bool isHerdr;

  const SessionRow({
    super.key,
    required this.session,
    required this.windowCount,
    required this.onTap,
    required this.onKill,
    required this.isHerdr,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final isAttached = session.attached;
    return MuxPress(
      onTap: onTap,
      borderRadius: 0,
      semanticLabel: session.name,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MuxSizes.rowLg),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Icon(Icons.terminal, size: 20, color: tokens.t2),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      session.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textBody,
                    ),
                    Text(
                      context.l10n.connWindowsCount(windowCount),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textMeta,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MuxSpacing.gapSm),
              MuxBadge(
                label: isAttached
                    ? context.l10n.connAttached
                    : context.l10n.connDetached,
                tone: isAttached ? MuxTone.ok : MuxTone.muted,
              ),
              MuxIconButton(
                icon: Icons.delete,
                tooltip: isHerdr
                    ? context.l10n.connKillWorkspaceTooltip
                    : context.l10n.connKillSessionTooltip,
                onPressed: onKill,
                color: tokens.bad,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
