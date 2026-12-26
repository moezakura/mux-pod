import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/connection_provider.dart' show Connection;
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_press.dart';

class CardHeader extends StatelessWidget {
  final Connection connection;
  final bool isExpanded;
  final bool hasActiveSessions;
  final bool hasDamagedKey;
  final VoidCallback onTap;

  const CardHeader({
    super.key,
    required this.connection,
    required this.isExpanded,
    required this.hasActiveSessions,
    required this.hasDamagedKey,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final tone = hasActiveSessions
        ? MuxTone.ok
        : (connection.lastConnectedAt != null ? MuxTone.warn : MuxTone.muted);
    return Semantics(
      expanded: isExpanded,
      child: MuxPress(
        onTap: onTap,
        borderRadius: 0,
        semanticLabel: connection.name,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: MuxSizes.rowLg),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(28, 8, 24, 8),
            child: Row(
              children: [
                Icon(Icons.dns, size: 20, color: tokens.t2),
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
                              connection.name,
                              maxLines: 1,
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
                      Text(
                        '${connection.host} · ${connection.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tokens.textMeta,
                      ),
                      if (hasDamagedKey) ...[
                        const SizedBox(height: MuxSpacing.gapSm),
                        DamagedKeyBadge(),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: MuxSpacing.gapSm),
                MuxStatusDot(tone: tone, size: 8),
                const SizedBox(width: MuxSpacing.gapSm),
                Icon(
                  isExpanded ? Icons.expand_less : Icons.expand_more,
                  size: 20,
                  color: tokens.t4,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DamagedKeyBadge extends StatelessWidget {
  const DamagedKeyBadge({super.key});

  @override
  Widget build(BuildContext context) {
    return MuxBadge(
      label: context.l10n.connDamagedKeyBadge,
      tone: MuxTone.bad,
      icon: Icons.warning_amber,
    );
  }
}
