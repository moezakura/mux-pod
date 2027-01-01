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
          padding: const EdgeInsets.fromLTRB(62, 10, 8, 2),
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
        _buildSessionTree(context),
        Padding(
          padding: const EdgeInsets.only(left: 62),
          child: Container(height: 1, color: tokens.l1),
        ),
        MuxSection(
          children: [
            MuxRow(
              leading: const Icon(Icons.add),
              title: _isHerdr
                  ? context.l10n.connNewWorkspace
                  : context.l10n.connNewSession,
              onTap: onNewSession,
            ),
            MuxRow(
              leading: const Icon(Icons.edit_outlined),
              title: context.l10n.connEdit,
              onTap: onEdit,
            ),
            MuxRow(
              leading: const Icon(Icons.delete_outline),
              title: context.l10n.connDelete,
              destructive: true,
              onTap: onDelete,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSessionTree(BuildContext context) {
    final tokens = context.mux;
    final Widget content;
    if (isLoading) {
      content = const Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [_SessionSkeletonRow(), _SessionSkeletonRow()],
      );
    } else if (sessionError != null) {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(62, 10, 24, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.warning_amber, size: 16, color: tokens.bad),
            const SizedBox(width: MuxSpacing.gapSm),
            Expanded(
              child: Text(
                sessionError!,
                style: tokens.textMeta.copyWith(color: tokens.badInk),
              ),
            ),
          ],
        ),
      );
    } else if (sessions.isEmpty) {
      content = Padding(
        padding: const EdgeInsets.fromLTRB(62, 10, 24, 12),
        child: Text(
          _isHerdr
              ? context.l10n.connNoWorkspacesFound
              : context.l10n.connNoSessionsFound,
          style: tokens.textMeta,
        ),
      );
    } else {
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildSessionRows(),
      );
    }

    final showGuide =
        sessionError == null && (isLoading || sessions.isNotEmpty);
    if (!showGuide) return content;

    return Stack(
      children: [
        Positioned(
          left: 37.5,
          top: 0,
          bottom: 0,
          width: 1,
          child: IgnorePointer(child: ColoredBox(color: tokens.l1)),
        ),
        content,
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

class _SessionSkeletonRow extends StatelessWidget {
  const _SessionSkeletonRow();

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    Widget bar(double width, double height) => Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: tokens.fill2,
        borderRadius: BorderRadius.circular(MuxRadii.rChip),
      ),
    );
    return SizedBox(
      height: MuxSizes.rowLg,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(62, 8, 24, 8),
        child: Row(
          children: [
            bar(20, 20),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  FractionallySizedBox(
                    widthFactor: 0.55,
                    child: bar(double.infinity, 12),
                  ),
                  const SizedBox(height: MuxSpacing.gapSm),
                  FractionallySizedBox(
                    widthFactor: 0.3,
                    child: bar(double.infinity, 10),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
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
          padding: const EdgeInsets.fromLTRB(62, 6, 8, 6),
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
                    const SizedBox(height: MuxSpacing.gapXs),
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
                icon: Icons.delete_outline,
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
