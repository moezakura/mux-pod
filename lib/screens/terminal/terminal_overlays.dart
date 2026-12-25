import 'package:flutter/material.dart';

import '../../theme/mux_tokens.dart';
import '../../l10n/l10n_ext.dart';

class LatencyIndicator extends StatelessWidget {
  final int latency;

  const LatencyIndicator({super.key, required this.latency});
  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final indicatorColor = latency < 100
        ? tokens.ok
        : latency < 300
        ? tokens.accent
        : latency < 500
        ? tokens.warn
        : tokens.bad;
    final color = indicatorColor.withValues(alpha: 0.8);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.bolt, size: 10, color: color),
        const SizedBox(width: 4),
        Text(
          '${latency}ms',
          style: tokens.textCap.copyWith(
            fontFamily: 'monospace',
            fontSize: 10,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// 未接続バナー。キー入力が無効な状態をヘッダー下に示す。
class DisconnectedBanner extends StatelessWidget {
  final bool isDark;

  const DisconnectedBanner({super.key, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: tokens.accentTint,
      child: Row(
        children: [
          Icon(Icons.lock_outline, size: 14, color: tokens.okInk),
          const SizedBox(width: 8),
          Text(
            context.l10n.termDisconnectedBanner,
            style: tokens.textCap.copyWith(
              fontFamily: 'monospace',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: tokens.okInk,
            ),
          ),
          const Spacer(),
          Text(
            'Herdr',
            style: tokens.textCap.copyWith(
              fontFamily: 'monospace',
              fontSize: 10,
              color: tokens.t3,
            ),
          ),
        ],
      ),
    );
  }
}
