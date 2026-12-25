import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/notification_panes_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_press.dart';
import 'alert_flag_style.dart';

/// Flat alert row with tap-to-jump and swipe-to-dismiss actions.
class AlertPaneCard extends StatelessWidget {
  final AlertPane alert;
  final VoidCallback onTap;
  final VoidCallback onDismiss;

  const AlertPaneCard({
    super.key,
    required this.alert,
    required this.onTap,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final flag = alert.primaryFlag;
    final tone = alertFlagTone(flag);
    final mono = AppTheme.monoTextStyle.fontFamily;
    final meta = [
      context.l10n.notifWindowPosition(alert.windowIndex, alert.windowName),
      context.l10n.notifPanePosition(alert.paneIndex),
      if (alert.currentCommand != null) ' • ${alert.currentCommand}',
    ].join();

    return Dismissible(
      key: Key(alert.key),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDismiss(),
      background: Container(
        color: tokens.badTint,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.notifications_off, size: 18, color: tokens.badInk),
            const SizedBox(width: 6),
            Text(
              context.l10n.notifDismiss,
              style: tokens.textCap.copyWith(color: tokens.badInk),
            ),
          ],
        ),
      ),
      child: MuxPress(
        borderRadius: 0,
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: MuxSizes.rowLg),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: alertFlagBackgroundColor(tokens, flag),
                    borderRadius: BorderRadius.circular(MuxRadii.rCtl),
                    border: Border.all(
                      color: alertFlagBorderColor(tokens, flag),
                    ),
                  ),
                  child: Icon(
                    alertFlagIcon(flag),
                    size: 18,
                    color: alertFlagIconColor(tokens, flag),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${alert.connectionName}: ${alert.sessionName}',
                              style: tokens.textBody.copyWith(
                                fontWeight: FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          MuxBadge(
                            label: alertFlagLabel(context.l10n, flag),
                            tone: tone,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alert.host,
                        style: tokens.textMeta.copyWith(fontFamily: mono),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        meta,
                        style: tokens.textMeta.copyWith(fontFamily: mono),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
