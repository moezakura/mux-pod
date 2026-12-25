import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_press.dart';

/// 通信エラーパネル（画面下部固定）。表示状態は親が保持する。
class CommErrorPanel extends StatelessWidget {
  final String body;
  final String title;
  final String detail;
  final bool expanded;
  final VoidCallback onToggleExpanded;
  final VoidCallback onRetry;
  final VoidCallback onClose;

  const CommErrorPanel({
    super.key,
    required this.body,
    required this.title,
    required this.detail,
    required this.expanded,
    required this.onToggleExpanded,
    required this.onRetry,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Container(
      key: const Key('comm_error_panel'),
      padding: const EdgeInsets.fromLTRB(14, 10, 10, 12),
      decoration: BoxDecoration(
        color: tokens.bg6,
        borderRadius: BorderRadius.circular(MuxRadii.rCard),
        border: Border.all(color: tokens.bad, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: tokens.bg1.withValues(alpha: 0.45),
            blurRadius: 14,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: MuxPress(
                  dip: true,
                  borderRadius: MuxRadii.rCtl,
                  onTap: onToggleExpanded,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 6,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.error_outline, color: tokens.bad, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tokens.textSub.copyWith(
                              color: tokens.t1,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 2),
                        Icon(
                          expanded ? Icons.expand_less : Icons.expand_more,
                          color: tokens.t2,
                          size: 18,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              MuxPress(
                dip: true,
                borderRadius: MuxRadii.rCtl,
                onTap: onRetry,
                semanticLabel: context.l10n.termReconnectNow,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 6,
                  ),
                  child: Text(
                    context.l10n.termReconnectNow,
                    style: tokens.textMeta.copyWith(
                      color: tokens.warnInk,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              MuxPress(
                dip: true,
                borderRadius: MuxRadii.rCtl,
                onTap: onClose,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(Icons.close, color: tokens.t2, size: 18),
                ),
              ),
            ],
          ),
          if (expanded) ...[
            Divider(color: tokens.l2, height: 20),
            Flexible(
              child: SingleChildScrollView(
                child: SelectableText(
                  '$body\n$detail',
                  style: tokens.textMeta.copyWith(
                    color: tokens.t2,
                    fontSize: 12,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
