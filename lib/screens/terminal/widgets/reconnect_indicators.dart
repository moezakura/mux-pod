import 'dart:math' as math;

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
    final l10n = context.l10n;
    final mono = tokens.textCap.copyWith(fontFamily: 'monospace');
    final disconnectedColor = tokens.badInk;
    final disconnectedStyle = mono.copyWith(
      fontSize: 11,
      color: disconnectedColor,
    );
    final badgeStyle = mono.copyWith(fontSize: 11, color: tokens.accentInk);
    final retryStyle = mono.copyWith(fontSize: 11, color: tokens.badInk);
    final scaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final baseTextStyle = DefaultTextStyle.of(context).style;

    double measure(String text, TextStyle style) {
      final painter = TextPainter(
        text: TextSpan(text: text, style: baseTextStyle.merge(style)),
        textDirection: textDirection,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final width = painter.width;
      painter.dispose();
      return width;
    }

    final disconnectedText = l10n.termDisconnected;
    final retryText = l10n.termRetry;
    final queuedText = queuedCount > 0 ? l10n.termChars(queuedCount) : null;
    final disconnectedFullWidth =
        measure(disconnectedText, disconnectedStyle).ceilToDouble() + 1;
    final badgeFullWidth = queuedText == null
        ? 0.0
        : measure(queuedText, badgeStyle).ceilToDouble() + 9;
    final retryFullWidth = math.max(
      MuxSizes.ctlH,
      measure(retryText, retryStyle).ceilToDouble() + 19,
    );

    Widget ellipsisText(String text, TextStyle style) {
      return Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: style,
      );
    }

    Widget badge(double width) {
      return SizedBox(
        width: width,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
          decoration: BoxDecoration(
            color: tokens.accentTint,
            borderRadius: BorderRadius.circular(4),
          ),
          child: ellipsisText(queuedText!, badgeStyle),
        ),
      );
    }

    Widget retryButton(double maxWidth) {
      return MuxPress(
        borderRadius: MuxRadii.rCtl,
        onTap: onReconnectNow,
        semanticLabel: retryText,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: MuxSizes.ctlH,
            minHeight: MuxSizes.ctlH,
            maxWidth: math.max(MuxSizes.ctlH, maxWidth),
          ),
          child: Align(
            widthFactor: 1,
            heightFactor: 1,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                border: Border.all(color: tokens.badBorder),
                borderRadius: BorderRadius.circular(MuxRadii.rChip),
              ),
              child: ellipsisText(retryText, retryStyle),
            ),
          ),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxWidth = constraints.maxWidth;
        final fullGap = MuxSpacing.gapSm;
        final fullWidth =
            12 +
            fullGap +
            disconnectedFullWidth +
            (queuedText != null ? fullGap + badgeFullWidth : 0) +
            fullGap +
            retryFullWidth;
        if (!maxWidth.isFinite || fullWidth <= maxWidth) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.link_off, size: 12, color: disconnectedColor),
              const SizedBox(width: MuxSpacing.gapSm),
              SizedBox(
                width: disconnectedFullWidth,
                child: ellipsisText(disconnectedText, disconnectedStyle),
              ),
              if (queuedText != null) ...[
                const SizedBox(width: MuxSpacing.gapSm),
                badge(badgeFullWidth),
              ],
              const SizedBox(width: MuxSpacing.gapSm),
              retryButton(retryFullWidth),
            ],
          );
        }

        final gap = MuxSpacing.gapXs;
        final fixedWidth = 12 + gap * (queuedText != null ? 3 : 2);
        if (maxWidth < fixedWidth + MuxSizes.ctlH) {
          return retryButton(maxWidth);
        }
        final retryWidth = math.min(
          retryFullWidth,
          math.max(
            MuxSizes.ctlH,
            math.min(maxWidth - fixedWidth, maxWidth * 0.45),
          ),
        );
        final textBudget = math.max(0.0, maxWidth - fixedWidth - retryWidth);
        var badgeWidth = 0.0;
        var disconnectedWidth = 0.0;
        if (queuedText != null) {
          if (textBudget >= badgeFullWidth) {
            badgeWidth = badgeFullWidth;
            disconnectedWidth = math.min(
              disconnectedFullWidth,
              textBudget - badgeWidth,
            );
          } else if (textBudget > 0) {
            disconnectedWidth = math.min(
              disconnectedFullWidth,
              math.min(textBudget, math.max(1.0, textBudget * 0.12)),
            );
            badgeWidth = math.max(0.0, textBudget - disconnectedWidth);
          }
        } else {
          disconnectedWidth = math.min(disconnectedFullWidth, textBudget);
        }
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.link_off, size: 12, color: disconnectedColor),
            SizedBox(width: gap),
            SizedBox(
              width: disconnectedWidth,
              child: ellipsisText(disconnectedText, disconnectedStyle),
            ),
            if (queuedText != null) ...[
              SizedBox(width: gap),
              badge(badgeWidth),
            ],
            SizedBox(width: gap),
            retryButton(retryWidth),
          ],
        );
      },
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
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: MuxSizes.ctlH,
              minHeight: MuxSizes.ctlH,
            ),
            child: Align(
              widthFactor: 1,
              heightFactor: 1,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isWaitingForNetwork)
                    Icon(Icons.signal_wifi_off, size: 12, color: tokens.warnInk)
                  else
                    SizedBox(
                      width: 10,
                      height: 10,
                      child: CircularProgressIndicator(
                        strokeWidth: 1.5,
                        color: tokens.warn,
                      ),
                    ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      statusText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mono.copyWith(fontSize: 11, color: tokens.warnInk),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
