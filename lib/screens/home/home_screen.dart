import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../navigation/current_tab_provider.dart';
import '../connections/connections_screen.dart';
import '../dashboard/dashboard_screen.dart';
import '../keys/keys_screen.dart';
import '../notifications/notification_panes_screen.dart';
import '../settings/settings_screen.dart';

import 'widgets/home_bottom_nav_bar.dart';

/// Home shell: tab order Servers | Keys | Dashboard | Alerts | Settings.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentTab = ref.watch(currentTabProvider);

    return Scaffold(
      body: IndexedStack(
        index: currentTab,
        children: const [
          ConnectionsScreen(), // 0: Servers
          KeysScreen(), // 1: Keys
          DashboardScreen(), // 2: Dashboard
          NotificationPanesScreen(), // 3: Alerts
          SettingsScreen(), // 4: Settings
        ],
      ),
      bottomNavigationBar: HomeBottomNavBar(
        currentTab: currentTab,
        onSelectTab: (index) =>
            ref.read(currentTabProvider.notifier).setTab(index),
      ),
    );
  }
}
