import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';

/// 再接続詳細パネル（カウントダウン表示の直下に開く）。
class ReconnectDetailPanel extends StatelessWidget {
  /// 自動再接続待機中の残り秒（null = 接続処理中）。
  final ValueListenable<int?> countdown;

  final int attempt;
  final bool visible;
  final double arrowRight;
  final double width;

  const ReconnectDetailPanel({
    super.key,
    required this.countdown,
    required this.attempt,
    required this.visible,
    this.arrowRight = 44,
    this.width = 264,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final panelColor = tokens.bg6;
    final remaining = countdown.value ?? 0;
    return ValueListenableBuilder<int?>(
      valueListenable: countdown,
      builder: (context, currentRemaining, _) {
        final seconds = currentRemaining ?? remaining;
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: width,
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              decoration: BoxDecoration(
                color: panelColor,
                border: Border.all(color: tokens.l2),
                borderRadius: BorderRadius.circular(MuxRadii.rCard),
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      if (visible)
                        SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: tokens.warn,
                          ),
                        )
                      else
                        const SizedBox(width: 14, height: 14),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          context.l10n.termReconnectingPanelTitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tokens.textSub.copyWith(
                            color: tokens.t1,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _panelRow(
                    context,
                    context.l10n.termNextReconnectLabel,
                    context.l10n.termSecondsValue(seconds),
                  ),
                  _panelRow(
                    context,
                    context.l10n.termAttemptsLabel,
                    context.l10n.termAttemptsValue(attempt),
                  ),
                  Divider(height: 18, thickness: 0.8, color: tokens.l2),
                  Text(
                    context.l10n.termAutoRetryNote,
                    style: tokens.textMeta.copyWith(color: tokens.t2),
                  ),
                ],
              ),
            ),
            Positioned(
              right: arrowRight,
              top: 3,
              child: RotationTransition(
                turns: const AlwaysStoppedAnimation(0.125),
                child: Container(width: 14, height: 14, color: panelColor),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _panelRow(BuildContext context, String label, String value) {
    final tokens = context.mux;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tokens.textMeta.copyWith(color: tokens.t2),
            ),
          ),
          Text(
            value,
            style: tokens.textMeta.copyWith(
              color: tokens.t1,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
