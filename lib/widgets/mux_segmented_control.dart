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
  const MuxSegmentedControl({super.key, required this.segments});

  final List<MuxSegment> segments;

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
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        segment.label,
                        maxLines: 1,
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
            ),
        ],
      ),
    );
  }
}
