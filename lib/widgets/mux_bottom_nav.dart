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
                  Icon(icon, size: 23, color: ink),
                  const SizedBox(height: MuxSpacing.gapXs),
                  Flexible(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: MuxSpacing.gapXs,
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          style: tokens.textCap.copyWith(
                            fontWeight: selected
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: ink,
                          ),
                        ),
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
