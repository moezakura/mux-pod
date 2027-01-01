import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/notification_panes_provider.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_row.dart';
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
    final l10n = context.l10n;
    final flag = alert.primaryFlag;
    final tone = alertFlagTone(flag);
    final position =
        '${l10n.notifWindowPosition(alert.windowIndex, alert.windowName)}'
        '${l10n.notifPanePosition(alert.paneIndex)}';
    final meta = [
      alert.host,
      position,
      if (alert.currentCommand != null) alert.currentCommand!,
    ].join(' • ');
    final badgeMaxWidth = (MediaQuery.sizeOf(context).width * 0.34)
        .clamp(64.0, 112.0)
        .toDouble();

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
              l10n.notifDismiss,
              style: tokens.textCap.copyWith(color: tokens.badInk),
            ),
          ],
        ),
      ),
      child: MuxRow(
        leading: SizedBox(
          width: 20,
          height: 20,
          child: Center(
            child: MuxStatusDot(
              tone: tone,
              size: 8,
              semanticLabel: alertFlagLabel(l10n, flag),
            ),
          ),
        ),
        title: '${alert.connectionName}: ${alert.sessionName}',
        subtitle: meta,
        trailing: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: badgeMaxWidth),
          child: MuxBadge(label: alertFlagLabel(l10n, flag), tone: tone),
        ),
        onTap: onTap,
      ),
    );
  }
}
