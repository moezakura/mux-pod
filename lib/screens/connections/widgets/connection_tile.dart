import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_press.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_sheet.dart';

/// 接続一覧のタイルWidget
class ConnectionTile extends StatelessWidget {
  final String name;
  final String host;
  final int port;
  final String username;
  final bool isConnected;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  const ConnectionTile({
    super.key,
    required this.name,
    required this.host,
    required this.port,
    required this.username,
    this.isConnected = false,
    this.onTap,
    this.onEdit,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return MuxRow(
      leading: const Icon(Icons.computer),
      title: name,
      subtitle: '$username@$host:$port',
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          MuxStatusDot(tone: isConnected ? MuxTone.ok : MuxTone.muted),
          const SizedBox(width: MuxSpacing.gapSm),
          SizedBox(
            width: MuxSizes.ctlH,
            height: MuxSizes.ctlH,
            child: Center(
              child: MuxPress(
                borderRadius: MuxRadii.rCtl,
                semanticLabel: MaterialLocalizations.of(
                  context,
                ).showMenuTooltip,
                onTap: () => _showActions(context),
                child: Icon(Icons.more_vert, size: 19, color: tokens.t2),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
    final l10n = context.l10n;
    final action = await showMuxSheet<String>(
      context,
      builder: (sheetContext, controller) => MuxSheet(
        padding: EdgeInsets.zero,
        child: SafeArea(
          top: false,
          child: MuxSection(
            children: [
              MuxRow(
                leading: const Icon(Icons.edit),
                title: l10n.connEdit,
                onTap: () => controller.close('edit'),
              ),
              MuxRow(
                leading: const Icon(Icons.delete),
                title: l10n.connDelete,
                destructive: true,
                onTap: () => controller.close('delete'),
              ),
            ],
          ),
        ),
      ),
    );
    switch (action) {
      case 'edit':
        onEdit?.call();
      case 'delete':
        onDelete?.call();
    }
  }
}
