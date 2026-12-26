import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_sheet.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';
import '../settings_row_keys.dart';
import '../widgets/settings_section_header.dart';

String networkLabel(AppLocalizations l10n, NetworkKind network) =>
    switch (network) {
      NetworkKind.mobile => l10n.settingsBackgroundMobile,
      NetworkKind.wifi => l10n.settingsBackgroundWifi,
      NetworkKind.unknown => l10n.settingsBackgroundUnknown,
    };

String modeLabel(AppLocalizations l10n, BackgroundMode mode) => switch (mode) {
  BackgroundMode.connection => l10n.settingsPowerConnection,
  BackgroundMode.balanced => l10n.settingsPowerBalanced,
  BackgroundMode.powerSaving => l10n.settingsPowerSaving,
};

String modeDescription(AppLocalizations l10n, BackgroundMode mode) =>
    switch (mode) {
      BackgroundMode.connection => l10n.settingsPowerConnectionDescription,
      BackgroundMode.balanced => l10n.settingsPowerBalancedDescription,
      BackgroundMode.powerSaving => l10n.settingsPowerSavingDescription,
    };

class BackgroundPowerSection extends ConsumerWidget {
  const BackgroundPowerSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final settings = ref.watch(settingsProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.settingsBackgroundPower,
          children: [
            for (final network in NetworkKind.values)
              KeyedSubtree(
                key: settingsRowKey('background-${network.name}'),
                child: MuxRow(
                  key: ValueKey('background-${network.name}'),
                  leading: Icon(
                    network == NetworkKind.wifi
                        ? Icons.wifi
                        : network == NetworkKind.mobile
                        ? Icons.signal_cellular_alt
                        : Icons.help_outline,
                  ),
                  title: networkLabel(l10n, network),
                  subtitle: modeLabel(
                    l10n,
                    settings.backgroundModeFor(network),
                  ),
                  showChevron: true,
                  onTap: () async {
                    final current = settings.backgroundModeFor(network);
                    final selected = await showMuxSheet<BackgroundMode>(
                      context,
                      builder: (sheetContext, controller) => MuxSheet(
                        title: networkLabel(l10n, network),
                        scrollable: true,
                        child: MuxSection(
                          showDivider: true,
                          dividerIndent: 28,
                          children: [
                            for (final mode in BackgroundMode.values)
                              MuxRow(
                                key: ValueKey('mode-${mode.name}'),
                                title: modeLabel(l10n, mode),
                                subtitle: modeDescription(l10n, mode),
                                selected: current == mode,
                                trailing: current == mode
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 20,
                                        color: sheetContext.mux.accentInk,
                                      )
                                    : null,
                                onTap: () => controller.close(mode),
                              ),
                          ],
                        ),
                      ),
                    );
                    if (selected != null && context.mounted) {
                      await ref
                          .read(settingsProvider.notifier)
                          .setBackgroundMode(network, selected);
                    }
                  },
                ),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 8, 24, 16),
          child: Text(
            l10n.settingsBackgroundPowerNote,
            style: context.mux.textMeta,
          ),
        ),
      ],
    );
  }
}

final backgroundPowerSearchDescriptors = [
  for (final network in NetworkKind.values)
    SettingsSearchItem(
      category: SettingsCategory.connection,
      orderInCategory: 14 + network.index,
      id: 'background-${network.name}',
      title: (l10n) => networkLabel(l10n, network),
      groupLabel: (l10n) => l10n.settingsBackgroundPower,
      description: (l10n) => l10n.settingsBackgroundPowerNote,
      valueLabels: [
        for (final mode in BackgroundMode.values)
          (l10n) => modeLabel(l10n, mode),
      ],
      icon: Icons.battery_saver,
    ),
];
