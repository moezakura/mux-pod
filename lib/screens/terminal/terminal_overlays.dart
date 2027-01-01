import 'package:flutter/material.dart';

import '../../theme/mux_tokens.dart';
import '../../l10n/l10n_ext.dart';

class LatencyIndicator extends StatelessWidget {
  final int latency;

  const LatencyIndicator({super.key, required this.latency});
  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final color = latency < 100
        ? tokens.okInk
        : latency < 300
        ? tokens.accentInk
        : latency < 500
        ? tokens.warnInk
        : tokens.badInk;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.bolt, size: 10, color: color),
        const SizedBox(width: 4),
        Text(
          '${latency}ms',
          style: tokens.textCap.copyWith(
            fontFamily: 'monospace',
            fontSize: 11,
            color: color,
          ),
        ),
      ],
    );
  }
}

/// 未接続バナー。キー入力が無効な状態をヘッダー下に示す。
class DisconnectedBanner extends StatelessWidget {
  final String backendLabel;

  const DisconnectedBanner({super.key, required this.backendLabel});

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: tokens.warnTint,
          border: Border(top: BorderSide(color: tokens.l1, width: 1)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 16, color: tokens.warnInk),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                context.l10n.termDisconnectedBanner,
                style: tokens.textMeta.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w600,
                  color: tokens.warnInk,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              backendLabel,
              style: tokens.textCap.copyWith(
                fontFamily: 'monospace',
                color: tokens.t3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
