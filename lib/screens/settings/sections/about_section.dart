import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../features/updater/updater.dart';
import '../../../services/version_info.dart';
import '../../../utils/external_links.dart';
import '../../../widgets/mux_row.dart';
import '../licenses_screen.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';
import '../settings_row_keys.dart';
import '../widgets/settings_section_header.dart';

/// About（このアプリについて）カテゴリ（フラット・グループ見出しなし）。
class AboutSection extends ConsumerWidget {
  const AboutSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final showUpdater =
        ref.watch(updateControllerProvider).phase != UpdatePhase.unsupported;

    return SettingsGroup(
      children: [
        MuxRow(
          key: settingsRowKey('version'),
          leading: const Icon(Icons.info),
          title: l10n.settingsVersion,
          subtitle: VersionInfo.version,
        ),
        MuxRow(
          key: settingsRowKey('sourceCode'),
          leading: const Icon(Icons.code),
          title: l10n.settingsSourceCode,
          subtitle: 'github.com/moezakura/mux-pod',
          showChevron: true,
          onTap: () => launchExternalUri(
            Uri.parse('https://github.com/moezakura/mux-pod'),
          ),
        ),
        MuxRow(
          key: settingsRowKey('licenses'),
          leading: const Icon(Icons.description),
          title: l10n.settingsLicenses,
          subtitle: l10n.settingsLicensesDescription,
          showChevron: true,
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const LicensesScreen()),
          ),
        ),
        if (showUpdater)
          KeyedSubtree(
            key: settingsRowKey('softwareUpdate'),
            child: const UpdateSettingsTile(),
          ),
      ],
    );
  }
}

/// About セクションの検索 descriptor（全3項目・フラット）。
///
/// フラットのため groupLabel は null。バージョン番号は動的值のため
/// ヘイストックには含めない（現在値は subtitle が担う・DR-11）。
final List<SettingsSearchItem> aboutSearchDescriptors = [
  SettingsSearchItem(
    category: SettingsCategory.about,
    orderInCategory: 0,
    id: 'version',
    title: (l10n) => l10n.settingsVersion,
    icon: Icons.info,
  ),
  SettingsSearchItem(
    category: SettingsCategory.about,
    orderInCategory: 1,
    id: 'sourceCode',
    title: (l10n) => l10n.settingsSourceCode,
    icon: Icons.code,
  ),
  SettingsSearchItem(
    category: SettingsCategory.about,
    orderInCategory: 2,
    id: 'licenses',
    title: (l10n) => l10n.settingsLicenses,
    description: (l10n) => l10n.settingsLicensesDescription,
    icon: Icons.description,
  ),
  ...updaterSearchDescriptors(order: 3),
];
