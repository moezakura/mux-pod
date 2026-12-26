import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../widgets/mux_bottom_nav.dart';

class HomeBottomNavBar extends StatelessWidget {
  const HomeBottomNavBar({
    super.key,
    required this.currentTab,
    required this.onSelectTab,
  });

  final int currentTab;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxBottomNav(
      currentIndex: currentTab,
      onSelected: onSelectTab,
      destinations: [
        MuxNavDestination(
          icon: Icons.dns_outlined,
          selectedIcon: Icons.dns_rounded,
          label: l10n.homeServers,
        ),
        MuxNavDestination(
          icon: Icons.key_outlined,
          selectedIcon: Icons.key_rounded,
          label: l10n.homeKeys,
        ),
        MuxNavDestination(
          icon: Icons.dashboard_outlined,
          selectedIcon: Icons.dashboard_rounded,
          label: l10n.dashTitle,
        ),
        MuxNavDestination(
          icon: Icons.notifications_outlined,
          selectedIcon: Icons.notifications_rounded,
          label: l10n.notifAlerts,
        ),
        MuxNavDestination(
          icon: Icons.settings_outlined,
          selectedIcon: Icons.settings_rounded,
          label: l10n.homeSettings,
        ),
      ],
    );
  }
}
