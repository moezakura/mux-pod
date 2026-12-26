import 'package:flutter/material.dart';

import '../theme/mux_tokens.dart';
import 'mux_press.dart';

class MuxNavDestination {
  const MuxNavDestination({
    required this.icon,
    required this.label,
    this.selectedIcon,
  });

  final IconData icon;
  final IconData? selectedIcon;
  final String label;
}

class MuxBottomNav extends StatelessWidget {
  const MuxBottomNav({
    super.key,
    required this.destinations,
    required this.currentIndex,
    required this.onSelected,
  });

  final List<MuxNavDestination> destinations;
  final int currentIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.bg2,
        border: Border(top: BorderSide(color: tokens.l1, width: 1)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: MuxSizes.bottomNav,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _MuxNavItem(
                    destination: destinations[i],
                    selected: i == currentIndex,
                    onTap: () => onSelected(i),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MuxNavItem extends StatelessWidget {
  const _MuxNavItem({
    required this.destination,
    required this.selected,
    required this.onTap,
  });

  final MuxNavDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final ink = selected ? tokens.accentInk : tokens.t3;
    final icon = selected
        ? (destination.selectedIcon ?? destination.icon)
        : destination.icon;
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      label: destination.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: MuxPress(
          dip: false,
          borderRadius: 0,
          onTap: onTap,
          child: ExcludeSemantics(
            child: SizedBox(
              height: MuxSizes.bottomNav,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 22, color: ink),
                  const SizedBox(height: MuxSpacing.gapXs),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MuxSpacing.gapXs,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final maxWidth = constraints.maxWidth;
                          final style = tokens.textCap.copyWith(
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: ink,
                          );
                          if (maxWidth <= 0 || destination.label.isEmpty) {
                            return const SizedBox.shrink();
                          }
                          final painter = TextPainter(
                            text: TextSpan(
                              text: destination.label,
                              style: style,
                            ),
                            maxLines: 1,
                            textDirection: Directionality.of(context),
                            textScaler: TextScaler.noScaling,
                          )..layout();
                          final baseWidth = painter.width;
                          painter.dispose();
                          if (baseWidth <= 0) {
                            return const SizedBox.shrink();
                          }
                          final fontSize = style.fontSize!;
                          final lineHeight = fontSize * (style.height ?? 1);
                          final hasBoundedHeight =
                              constraints.maxHeight.isFinite &&
                              constraints.maxHeight > 0;
                          final maxOneLineFactor = hasBoundedHeight
                              ? constraints.maxHeight / lineHeight
                              : 2.0;
                          final maxTwoLineFactor = hasBoundedHeight
                              ? constraints.maxHeight / (lineHeight * 2)
                              : 1.0;
                          final systemFactor =
                              MediaQuery.textScalerOf(context).scale(fontSize) /
                              fontSize;
                          if (baseWidth <= maxWidth) {
                            final widthFactor = (maxWidth - 0.5) / baseWidth;
                            var factor = systemFactor < maxOneLineFactor
                                ? systemFactor
                                : maxOneLineFactor;
                            if (factor > widthFactor) factor = widthFactor;
                            return Text(
                              destination.label,
                              maxLines: 1,
                              softWrap: false,
                              textAlign: TextAlign.center,
                              textScaler: TextScaler.linear(factor),
                              style: style,
                            );
                          }
                          var factor = systemFactor < 1.0 ? systemFactor : 1.0;
                          if (factor > maxTwoLineFactor) {
                            factor = maxTwoLineFactor;
                          }
                          return Text(
                            destination.label,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            textScaler: TextScaler.linear(factor),
                            style: style,
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
