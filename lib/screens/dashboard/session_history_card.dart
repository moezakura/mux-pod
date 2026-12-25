import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/active_session_provider.dart';
import '../../providers/connection_provider.dart';
import '../../providers/key_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_sheet.dart' show showMuxConfirm;

class SessionHistoryCard extends ConsumerWidget {
  final ActiveSession session;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const SessionHistoryCard({
    super.key,
    required this.session,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tokens = context.mux;
    final isAttached = session.isAttached;

    final connectionsState = ref.watch(connectionsProvider);
    String? connectionKeyId;
    for (final c in connectionsState.connections) {
      if (c.id == session.connectionId) {
        connectionKeyId = c.keyId;
        break;
      }
    }
    final keysState = ref.watch(keysProvider);
    final hasDamagedKey = isKeyDamaged(keysState, connectionKeyId);

    return Dismissible(
      key: Key(session.key),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: tokens.badTint,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, size: 20, color: tokens.bad),
            const SizedBox(width: MuxSpacing.gapSm),
            Text(
              context.l10n.dashRemove,
              style: tokens.textMeta.copyWith(color: tokens.bad),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) => showMuxConfirm(
        context,
        title: context.l10n.dashRemoveFromHistoryTitle,
        message: context.l10n.dashRemoveFromHistoryMessage(session.sessionName),
        confirmLabel: context.l10n.dashRemove,
        cancelLabel: context.l10n.appCancel,
        destructive: true,
      ),
      onDismissed: (_) => onRemove(),
      child: MuxPress(
        onTap: onTap,
        borderRadius: 0,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: isAttached ? tokens.accentTint : tokens.fill2,
                    borderRadius: BorderRadius.circular(MuxRadii.rCtl),
                    border: isAttached
                        ? Border.all(color: tokens.accentBorder)
                        : null,
                  ),
                  child: SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.terminal,
                      size: 20,
                      color: isAttached ? tokens.accentInk : tokens.t3,
                    ),
                  ),
                ),
                const SizedBox(width: MuxSpacing.touchGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              '${session.connectionName}: ${session.sessionName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textBody.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          if (hasDamagedKey) ...[
                            const SizedBox(width: MuxSpacing.gapSm),
                            Icon(
                              Icons.warning_amber,
                              size: 16,
                              color: tokens.bad,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: MuxSpacing.gapXs),
                      Row(
                        children: [
                          MuxStatusDot(
                            tone: isAttached ? MuxTone.ok : MuxTone.muted,
                          ),
                          const SizedBox(width: MuxSpacing.gapSm),
                          Flexible(
                            child: Text(
                              session.host,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textMeta,
                            ),
                          ),
                          Text(' • ', style: tokens.textMeta),
                          Text(
                            _formatRelativeTime(
                              context.l10n,
                              session.lastAccessedAt ?? session.connectedAt,
                            ),
                            style: tokens.textMeta,
                          ),
                        ],
                      ),
                      if (hasDamagedKey) ...[
                        const SizedBox(height: MuxSpacing.gapSm),
                        MuxBadge(
                          label: context.l10n.dashDamagedKeyInUse,
                          tone: MuxTone.bad,
                        ),
                      ],
                      const SizedBox(height: MuxSpacing.gapXs),
                      Row(
                        children: [
                          Text(
                            context.l10n.appWindowCount(session.windowCount),
                            style: tokens.textCap,
                          ),
                          if (session.lastPaneId != null) ...[
                            Text(' • ', style: tokens.textCap),
                            Icon(Icons.history, size: 12, color: tokens.t3),
                            const SizedBox(width: MuxSpacing.gapXs),
                            Flexible(
                              child: Text(
                                context.l10n.dashLastWindow(
                                  session.lastWindowIndex ?? 0,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tokens.textCap,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: MuxSpacing.gapMd),
                Icon(Icons.chevron_right, size: 16, color: tokens.t4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatRelativeTime(AppLocalizations l10n, DateTime dateTime) {
    final now = DateTime.now();
    final diff = now.difference(dateTime);

    if (diff.inSeconds < 60) {
      return l10n.dashTimeJustNow;
    } else if (diff.inMinutes < 60) {
      return l10n.dashTimeMinutesAgo(diff.inMinutes);
    } else if (diff.inHours < 24) {
      return l10n.dashTimeHoursAgo(diff.inHours);
    } else if (diff.inDays < 7) {
      return l10n.dashTimeDaysAgo(diff.inDays);
    } else {
      return l10n.dashTimeWeeksAgo((diff.inDays / 7).floor());
    }
  }
}
