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
    final l10n = context.l10n;
    final details = [
      body,
      detail,
    ].where((part) => part.trim().isNotEmpty).join('\n');

    return Semantics(
      liveRegion: true,
      child: Container(
        key: const Key('comm_error_panel'),
        padding: const EdgeInsets.fromLTRB(14, 8, 8, 12),
        decoration: BoxDecoration(
          color: tokens.bg6,
          borderRadius: BorderRadius.circular(MuxRadii.rCard),
          border: Border.all(color: tokens.bad),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(
                alpha: tokens.brightness == Brightness.dark ? 0.35 : 0.12,
              ),
              blurRadius: 14,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final tight =
                constraints.maxHeight.isFinite && constraints.maxHeight < 140;
            final stackHeader =
                constraints.maxWidth < 300 ||
                MediaQuery.textScalerOf(context).scale(13) > 17;
            final titleButton = MuxPress(
              borderRadius: MuxRadii.rCtl,
              onTap: onToggleExpanded,
              semanticLabel: title,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: MuxSizes.ctlH),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: tokens.bad, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tokens.textSub.copyWith(
                            color: tokens.t1,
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
            );
            final retryButton = MuxPress(
              borderRadius: MuxRadii.rCtl,
              onTap: onRetry,
              semanticLabel: l10n.termReconnectNow,
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minWidth: MuxSizes.ctlH,
                  minHeight: MuxSizes.ctlH,
                ),
                child: Align(
                  widthFactor: 1,
                  heightFactor: 1,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      l10n.termReconnectNow,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textMeta.copyWith(
                        color: tokens.warnInk,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            );
            final closeButton = MuxPress(
              borderRadius: MuxRadii.rCtl,
              onTap: onClose,
              semanticLabel: l10n.termClose,
              child: SizedBox(
                width: MuxSizes.ctlH,
                height: MuxSizes.ctlH,
                child: Center(
                  child: Icon(Icons.close, size: 18, color: tokens.t2),
                ),
              ),
            );
            final header = stackHeader
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: titleButton),
                          closeButton,
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.only(left: 4),
                        child: retryButton,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: titleButton),
                      retryButton,
                      closeButton,
                    ],
                  );

            final detailsText = SelectableText(
              details,
              style: tokens.textMeta.copyWith(color: tokens.t2),
            );

            if (tight) {
              return SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    header,
                    if (expanded) ...[const SizedBox(height: 8), detailsText],
                  ],
                ),
              );
            }

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                header,
                if (expanded) ...[
                  Divider(color: tokens.l2, height: 20),
                  Flexible(child: SingleChildScrollView(child: detailsText)),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
