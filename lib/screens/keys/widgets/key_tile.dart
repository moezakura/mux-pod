import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/key_provider.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_press.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_sheet.dart';

/// SSH鍵を表示するタイルウィジェット
class KeyTile extends StatelessWidget {
  final SshKeyMeta keyMeta;
  final VoidCallback? onTap;
  final VoidCallback? onCopyPublicKey;
  final VoidCallback? onDelete;

  const KeyTile({
    super.key,
    required this.keyMeta,
    this.onTap,
    this.onCopyPublicKey,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;

    return MuxPress(
      borderRadius: 0,
      onTap: onTap ?? () => _showActions(context),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: MuxSizes.rowLg),
        child: Padding(
          padding: const EdgeInsets.only(left: 28, right: 8),
          child: Row(
            children: [
              Icon(_getKeyTypeIcon(), size: 20, color: tokens.t2),
              const SizedBox(width: 14),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keyMeta.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tokens.textBody,
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: MuxSpacing.gapSm,
                        runSpacing: 4,
                        children: [
                          Text(
                            '${_getKeyTypeLabel()} · '
                            '${_sourceLabel(context)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tokens.textMeta,
                          ),
                          if (!keyMeta.isAvailable)
                            _buildUnavailableBadge(context),
                          if (keyMeta.hasPassphrase)
                            Icon(
                              Icons.lock_outline,
                              size: 13,
                              color: tokens.t3,
                            ),
                        ],
                      ),
                      if (keyMeta.fingerprint != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          keyMeta.fingerprint!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tokens.textMeta.copyWith(
                            fontFamily: 'monospace',
                            color: tokens.t3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(width: MuxSpacing.gapXs),
              MuxIconButton(
                icon: Icons.more_horiz,
                tooltip: MaterialLocalizations.of(context).showMenuTooltip,
                iconSize: 20,
                color: tokens.t3,
                size: MuxSizes.ctlH,
                onPressed: () => _showActions(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showActions(BuildContext context) async {
    final l10n = context.l10n;
    final action = await showMuxSheet<String>(
      context,
      builder: (sheetContext, controller) {
        return MuxSheet(
          padding: EdgeInsets.zero,
          child: SafeArea(
            top: false,
            child: MuxSection(
              children: [
                MuxRow(
                  leading: const Icon(Icons.copy),
                  title: l10n.keyMgmtCopyPublicKey,
                  enabled:
                      keyMeta.publicKey != null &&
                      keyMeta.publicKey!.isNotEmpty,
                  onTap:
                      keyMeta.publicKey != null && keyMeta.publicKey!.isNotEmpty
                      ? () => controller.close('copy')
                      : null,
                ),
                MuxRow(
                  leading: const Icon(Icons.delete),
                  title: l10n.keyMgmtDelete,
                  destructive: true,
                  onTap: () => controller.close('delete'),
                ),
              ],
            ),
          ),
        );
      },
    );
    if (!context.mounted) return;
    switch (action) {
      case 'copy':
        onCopyPublicKey?.call();
      case 'delete':
        onDelete?.call();
    }
  }

  IconData _getKeyTypeIcon() {
    if (keyMeta.type.contains('ed25519')) {
      return Icons.vpn_key;
    } else if (keyMeta.type.contains('rsa')) {
      return Icons.key;
    }
    return Icons.security;
  }

  String _getKeyTypeLabel() {
    if (keyMeta.type == 'ed25519') {
      return 'Ed25519';
    } else if (keyMeta.type.startsWith('rsa-')) {
      final bits = keyMeta.type.split('-').last;
      return 'RSA $bits';
    }
    return keyMeta.type.toUpperCase();
  }

  String _sourceLabel(BuildContext context) {
    return keyMeta.source == KeySource.generated
        ? context.l10n.keyMgmtGenerated
        : context.l10n.keyMgmtImported;
  }

  /// 破損鍵（秘密鍵を読み出せない鍵）のバッジ
  Widget _buildUnavailableBadge(BuildContext context) {
    return MuxBadge(label: context.l10n.keyMgmtUnavailable, tone: MuxTone.bad);
  }
}
