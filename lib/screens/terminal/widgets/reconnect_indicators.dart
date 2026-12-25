import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_press.dart';

/// 切断中インジケーター（キュー件数と強制再接続のみ表示）。
class DisconnectedIndicator extends StatelessWidget {
  final int queuedCount;
  final VoidCallback onReconnectNow;

  const DisconnectedIndicator({
    super.key,
    required this.queuedCount,
    required this.onReconnectNow,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final mono = tokens.textCap.copyWith(fontFamily: 'monospace');
    final disconnectedColor = tokens.bad.withValues(alpha: 0.8);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.link_off, size: 12, color: disconnectedColor),
        const SizedBox(width: 6),
        Text(
          context.l10n.termDisconnected,
          style: mono.copyWith(fontSize: 10, color: disconnectedColor),
        ),
        if (queuedCount > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
            decoration: BoxDecoration(
              color: tokens.accent.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              context.l10n.termChars(queuedCount),
              style: mono.copyWith(fontSize: 9, color: tokens.accent),
            ),
          ),
        ],
        const SizedBox(width: 8),
        MuxPress(
          borderRadius: 4,
          onTap: onReconnectNow,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
              border: Border.all(color: tokens.bad.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              context.l10n.termRetry,
              style: mono.copyWith(fontSize: 9, color: tokens.bad),
            ),
          ),
        ),
      ],
    );
  }
}

/// 再接続中インジケーター。タップで再接続詳細パネルを開閉する。
class ReconnectingIndicator extends StatelessWidget {
  final ValueListenable<int?> countdown;
  final bool isWaitingForNetwork;
  final int attempt;
  final VoidCallback onTap;

  const ReconnectingIndicator({
    super.key,
    required this.countdown,
    required this.isWaitingForNetwork,
    required this.attempt,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final mono = tokens.textCap.copyWith(fontFamily: 'monospace');
    final warnColor = tokens.warn.withValues(alpha: 0.8);
    return ValueListenableBuilder<int?>(
      valueListenable: countdown,
      builder: (context, remainingSeconds, _) {
        final isWaitingForRetry =
            remainingSeconds != null && !isWaitingForNetwork;

        final String statusText;
        if (isWaitingForNetwork) {
          statusText = context.l10n.termOffline;
        } else if (isWaitingForRetry) {
          statusText = '${remainingSeconds}s ($attempt)';
        } else {
          statusText =
              context.l10n.termReconnecting +
              (attempt > 1 ? ' ($attempt)' : '');
        }

        return MuxPress(
          borderRadius: MuxRadii.rCtl,
          onTap: onTap,
          semanticLabel: statusText,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isWaitingForNetwork)
                Icon(Icons.signal_wifi_off, size: 12, color: warnColor)
              else
                SizedBox(
                  width: 10,
                  height: 10,
                  child: CircularProgressIndicator(
                    strokeWidth: 1.5,
                    color: warnColor,
                  ),
                ),
              const SizedBox(width: 6),
              Text(
                statusText,
                style: mono.copyWith(fontSize: 10, color: warnColor),
              ),
            ],
          ),
        );
      },
    );
  }
}
