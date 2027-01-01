import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_press.dart';

class MuxSegment {
  const MuxSegment({
    this.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Key? key;
  final String label;
  final bool selected;
  final VoidCallback onTap;
}

class MuxSegmentedControl extends StatelessWidget {
  const MuxSegmentedControl({
    super.key,
    required this.segments,
    this.fitLabels = false,
  });

  final List<MuxSegment> segments;

  /// ラベルの実測幅で各セグメントを配分する（既定は等幅）。
  final bool fitLabels;

  static int _segmentWidth(BuildContext context, String label) {
    final tokens = context.mux;
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    final locale = Localizations.maybeLocaleOf(context);
    final defaultStyle = DefaultTextStyle.of(context).style;
    final bold = MediaQuery.boldTextOf(context);
    var labelWidth = 0.0;
    for (final weight in const [FontWeight.w500, FontWeight.w600]) {
      var style = defaultStyle.merge(
        tokens.textMeta.copyWith(fontWeight: weight),
      );
      if (bold) {
        style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
      }
      final painter = TextPainter(
        text: TextSpan(text: label, style: style),
        textDirection: textDirection,
        textScaler: textScaler,
        locale: locale,
        maxLines: 1,
      )..layout();
      if (painter.width > labelWidth) labelWidth = painter.width;
      painter.dispose();
    }
    return (labelWidth + MuxSpacing.gapSm * 2).ceil();
  }

  static double requiredWidth(BuildContext context, List<String> labels) {
    var total = 0;
    for (final label in labels) {
      total += _segmentWidth(context, label);
    }
    return total.toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final radius = BorderRadius.circular(MuxRadii.rCtl);
    return Container(
      height: MuxSizes.ctlH,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(color: tokens.bg1, borderRadius: radius),
      foregroundDecoration: BoxDecoration(
        borderRadius: radius,
        border: Border.all(color: tokens.l1),
      ),
      child: Row(
        children: [
          for (final segment in segments)
            Expanded(
              flex: fitLabels ? _segmentWidth(context, segment.label) : 1,
              child: Semantics(
                selected: segment.selected,
                button: true,
                label: segment.label,
                onTap: segment.onTap,
                excludeSemantics: true,
                child: MuxPress(
                  key: segment.key,
                  onTap: segment.onTap,
                  borderRadius: 0,
                  child: AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : MuxMotion.pressFade,
                    curve: MuxMotion.out,
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(
                      horizontal: MuxSpacing.gapSm,
                    ),
                    color: segment.selected ? tokens.fill3 : Colors.transparent,
                    child: Text(
                      segment.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: tokens.textMeta.copyWith(
                        color: segment.selected ? tokens.t1 : tokens.t2,
                        fontWeight: segment.selected
                            ? FontWeight.w600
                            : FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
