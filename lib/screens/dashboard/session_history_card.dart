import 'dart:ui' as ui;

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
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(13) > 18;
    final relativeTime = _formatRelativeTime(
      context.l10n,
      session.lastAccessedAt ?? session.connectedAt,
    );
    final windowsMeta = _formatWindowsMeta(context);

    return Dismissible(
      key: Key(session.key),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        color: tokens.badTint,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.delete_outline, size: 20, color: tokens.bad),
            const SizedBox(width: MuxSpacing.gapSm),
            Text(
              context.l10n.dashRemove,
              style: tokens.textSub.copyWith(
                color: tokens.badInk,
                fontWeight: FontWeight.w500,
              ),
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
          constraints: const BoxConstraints(minHeight: MuxSizes.rowLg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 24, 8),
            child: Row(
              children: [
                Icon(Icons.terminal, size: 20, color: tokens.t2),
                const SizedBox(width: 14),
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
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textTitle,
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
                            semanticLabel: isAttached
                                ? context.l10n.connAttached
                                : context.l10n.connDetached,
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
                        ],
                      ),
                      if (hasDamagedKey) ...[
                        const SizedBox(height: MuxSpacing.gapSm),
                        MuxBadge(
                          label: context.l10n.dashDamagedKeyInUse,
                          tone: MuxTone.bad,
                        ),
                      ],
                      if (compact) ...[
                        const SizedBox(height: MuxSpacing.gapSm),
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: MuxSpacing.gapSm,
                          runSpacing: MuxSpacing.gapXs,
                          children: [
                            Text(
                              relativeTime,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textMeta.copyWith(
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            Text(
                              windowsMeta,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textCap.copyWith(
                                color: tokens.t3,
                                fontFeatures: const [
                                  ui.FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                if (!compact) ...[
                  const SizedBox(width: MuxSpacing.gapMd),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 96),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          relativeTime,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: tokens.textMeta.copyWith(
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                        const SizedBox(height: MuxSpacing.gapXs),
                        Text(
                          windowsMeta,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.end,
                          style: tokens.textCap.copyWith(
                            color: tokens.t3,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(width: MuxSpacing.gapSm),
                Icon(Icons.chevron_right, size: 16, color: tokens.t4),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatWindowsMeta(BuildContext context) {
    final l10n = context.l10n;
    final count = l10n.appWindowCount(session.windowCount);
    if (session.lastPaneId == null) return count;
    return '$count · ${l10n.dashLastWindow(session.lastWindowIndex ?? 0)}';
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
