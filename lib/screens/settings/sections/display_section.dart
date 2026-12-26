import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/dialogs/font_family_dialog.dart';
import '../../../widgets/dialogs/font_size_dialog.dart';
import '../../../widgets/dialogs/min_font_size_dialog.dart';
import '../../../widgets/dialogs/theme_dialog.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_sheet.dart';
import '../../../widgets/mux_switch.dart';
import '../pickers/adjust_mode_picker.dart';
import '../pickers/language_picker.dart';
import '../pickers/orientation_picker.dart';
import '../pickers/refresh_rate_picker.dart';
import '../pickers/slider_dialog.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';
import '../settings_row_keys.dart';
import '../widgets/settings_section_header.dart';

/// Display（表示）カテゴリ: 外観 / ターミナル表示 / 画面 の3グループ。
class DisplaySection extends ConsumerWidget {
  const DisplaySection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.settingsGroupAppearance,
          children: [
            MuxRow(
              key: settingsRowKey('theme'),
              leading: const Icon(Icons.dark_mode),
              title: l10n.settingsTheme,
              subtitle: _themeLabel(l10n, settings.themeMode),
              showChevron: true,
              onTap: () async {
                final mode = await showMuxSheet<AppThemeMode>(
                  context,
                  builder: (context, controller) =>
                      ThemeDialog(currentMode: settings.themeMode),
                );
                if (mode != null) {
                  ref.read(settingsProvider.notifier).setThemeMode(mode);
                }
              },
            ),
            if (settings.amoledMode &&
                defaultTargetPlatform == TargetPlatform.android) ...[
              MuxRow(
                leading: const Icon(Icons.brightness_low),
                title: l10n.amoledUltra,
                subtitle: l10n.amoledUltraHint,
                trailing: MuxSwitch(
                  value: settings.ultraDim > 0,
                  semanticLabel: l10n.amoledUltra,
                  onChanged: (on) => ref
                      .read(settingsProvider.notifier)
                      .setUltraDim(on ? 50 : 0),
                ),
              ),
              if (settings.ultraDim > 0)
                MuxRow(
                  leading: const Icon(Icons.tonality),
                  title: l10n.ultraDim,
                  subtitle: '${settings.ultraDim}%',
                  showChevron: true,
                  onTap: () => showSliderDialog(
                    context,
                    ref,
                    title: l10n.ultraDim,
                    value: settings.ultraDim.toDouble(),
                    min: 1,
                    max: 80,
                    valueSuffix: '%',
                    onSave: (value) => ref
                        .read(settingsProvider.notifier)
                        .setUltraDim(value.round()),
                  ),
                ),
            ],
            MuxRow(
              key: settingsRowKey('language'),
              leading: const Icon(Icons.language),
              title: l10n.settingsLanguage,
              subtitle: _languageLabel(l10n, settings.language),
              showChevron: true,
              onTap: () => showLanguagePicker(context, ref, settings.language),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupTerminal,
          children: [
            MuxRow(
              key: settingsRowKey('showCursor'),
              leading: const Icon(Icons.abc),
              title: l10n.settingsShowCursor,
              subtitle: l10n.settingsShowCursorDescription,
              trailing: MuxSwitch(
                value: settings.showTerminalCursor,
                semanticLabel: l10n.settingsShowCursor,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setShowTerminalCursor(value);
                },
              ),
            ),
            MuxRow(
              key: settingsRowKey('openLinksDirectly'),
              leading: const Icon(Icons.link),
              title: l10n.settingsOpenLinksDirectly,
              subtitle: l10n.settingsOpenLinksDirectlyDescription,
              trailing: MuxSwitch(
                value: settings.openLinksDirectly,
                semanticLabel: l10n.settingsOpenLinksDirectly,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setOpenLinksDirectly(value);
                },
              ),
            ),
            MuxRow(
              key: settingsRowKey('experimentalHerdrCaretPosition'),
              leading: const Icon(Icons.science),
              title: l10n.settingsExperimentalHerdrCaretPositionTitle,
              subtitle: l10n.settingsExperimentalHerdrCaretPositionDescription,
              trailing: MuxSwitch(
                value: settings.experimentalHerdrCaretPositionEnabled,
                semanticLabel: l10n.settingsExperimentalHerdrCaretPositionTitle,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setExperimentalHerdrCaretPositionEnabled(value);
                },
              ),
            ),
            MuxRow(
              key: settingsRowKey('experimentalHerdrHyperlinks'),
              leading: const Icon(Icons.science),
              title: l10n.settingsExperimentalHerdrHyperlinksTitle,
              subtitle: l10n.settingsExperimentalHerdrHyperlinksDescription,
              trailing: MuxSwitch(
                value: settings.experimentalHerdrHyperlinksEnabled,
                semanticLabel: l10n.settingsExperimentalHerdrHyperlinksTitle,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setExperimentalHerdrHyperlinksEnabled(value);
                },
              ),
            ),
            MuxRow(
              key: settingsRowKey('adjustMode'),
              leading: const Icon(Icons.tune),
              title: l10n.settingsAdjustMode,
              subtitle: _adjustModeLabel(l10n, settings.adjustMode),
              showChevron: true,
              onTap: () =>
                  showAdjustModePicker(context, ref, settings.adjustMode),
            ),
            MuxRow(
              key: settingsRowKey('fontSize'),
              leading: const Icon(Icons.text_fields),
              title: l10n.settingsFontSize,
              subtitle: settings.isAutoFit
                  ? l10n.settingsFontSizeAutoFit(settings.fontSize.toInt())
                  : '${settings.fontSize.toInt()} pt',
              enabled: !settings.isAutoFit,
              showChevron: true,
              onTap: settings.isAutoFit
                  ? null
                  : () async {
                      final size = await showMuxSheet<double>(
                        context,
                        builder: (context, controller) =>
                            FontSizeDialog(currentSize: settings.fontSize),
                      );
                      if (size != null) {
                        ref.read(settingsProvider.notifier).setFontSize(size);
                      }
                    },
            ),
            MuxRow(
              key: settingsRowKey('fontFamily'),
              leading: const Icon(Icons.font_download),
              title: l10n.settingsFontFamily,
              subtitle: settings.fontFamily,
              showChevron: true,
              onTap: () async {
                final family = await showMuxSheet<String>(
                  context,
                  builder: (context, controller) =>
                      FontFamilyDialog(currentFamily: settings.fontFamily),
                );
                if (family != null) {
                  ref.read(settingsProvider.notifier).setFontFamily(family);
                }
              },
            ),
            MuxRow(
              key: settingsRowKey('minFontSize'),
              leading: const Icon(Icons.format_size),
              title: l10n.settingsMinimumFontSize,
              subtitle: settings.isAutoFit
                  ? l10n.settingsMinFontSizeAutoFitLimit(
                      settings.minFontSize.toInt(),
                    )
                  : l10n.settingsMinFontSizeNotUsed(
                      settings.minFontSize.toInt(),
                    ),
              enabled: settings.isAutoFit,
              showChevron: true,
              onTap: settings.isAutoFit
                  ? () async {
                      final size = await showMuxSheet<double>(
                        context,
                        builder: (context, controller) => MinFontSizeDialog(
                          currentSize: settings.minFontSize,
                        ),
                      );
                      if (size != null) {
                        ref
                            .read(settingsProvider.notifier)
                            .setMinFontSize(size);
                      }
                    }
                  : null,
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupScreen,
          children: [
            MuxRow(
              key: settingsRowKey('keepScreenOn'),
              leading: const Icon(Icons.brightness_high),
              title: l10n.settingsKeepScreenOn,
              subtitle: l10n.settingsKeepScreenOnDescription,
              trailing: MuxSwitch(
                value: settings.keepScreenOn,
                semanticLabel: l10n.settingsKeepScreenOn,
                onChanged: (value) {
                  ref.read(settingsProvider.notifier).setKeepScreenOn(value);
                },
              ),
            ),
            MuxRow(
              key: settingsRowKey('screenOrientation'),
              leading: const Icon(Icons.screen_rotation),
              title: l10n.settingsScreenOrientation,
              subtitle: _orientationLabel(l10n, settings.screenOrientation),
              showChevron: true,
              onTap: () => showOrientationPicker(
                context,
                ref,
                settings.screenOrientation,
              ),
            ),
            MuxRow(
              key: settingsRowKey('maxRefreshRate'),
              leading: const Icon(Icons.speed),
              title: l10n.settingsMaxRefreshRate,
              subtitle: _refreshRateLabel(l10n, settings.refreshRate),
              showChevron: true,
              onTap: () =>
                  showRefreshRatePicker(context, ref, settings.refreshRate),
            ),
          ],
        ),
      ],
    );
  }

  String _themeLabel(AppLocalizations l10n, AppThemeMode mode) {
    switch (mode) {
      case AppThemeMode.amoled:
        return l10n.themeAmoled;
      case AppThemeMode.dark:
        return l10n.themeDark;
      case AppThemeMode.light:
        return l10n.themeLight;
    }
  }

  String _adjustModeLabel(AppLocalizations l10n, String mode) {
    switch (mode) {
      case 'autoFit':
        return l10n.settingsAdjustModeAutoFit;
      case 'autoResize':
        return l10n.settingsAdjustModeAutoResize;
      default:
        return l10n.settingsAdjustModeNone;
    }
  }

  /// 言語設定の現在値ラベル（A4 規約: AppLocalizations 引数で BuildContext 非依存に統一・DR-11）
  String _languageLabel(AppLocalizations l10n, String value) {
    switch (value) {
      case 'ja':
        return l10n.languageJapanese;
      case 'en':
        return l10n.languageEnglish;
      default:
        // 'system' は説明付き表記（例: System (follow device)）
        return l10n.languageSystemDescription;
    }
  }

  String _orientationLabel(AppLocalizations l10n, String value) {
    switch (value) {
      case 'portrait':
        return l10n.settingsOrientationPortrait;
      case 'landscape':
        return l10n.settingsOrientationLandscape;
      default:
        return l10n.settingsOrientationAuto;
    }
  }

  String _refreshRateLabel(AppLocalizations l10n, String value) {
    switch (value) {
      case '120':
        return '120 Hz';
      case '90':
        return '90 Hz';
      case '60':
        return '60 Hz';
      default:
        return l10n.settingsRefreshRateAuto;
    }
  }
}

/// Display セクションの検索 descriptor（全13項目・3グループ）。
///
/// 値ラベルは静的選択肢（en/ja 両解決）を descriptor に列挙する。
/// 現在値（subtitle）は動的のためヘイストックに含めない（DR-11・critic H2）。
final List<SettingsSearchItem> displaySearchDescriptors = [
  // --- 外観（Appearance） ---
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 0,
    id: 'theme',
    title: (l10n) => l10n.settingsTheme,
    valueLabels: [
      (l10n) => l10n.themeDark,
      (l10n) => l10n.themeLight,
      (l10n) => l10n.themeAmoled,
      if (defaultTargetPlatform == TargetPlatform.android) ...[
        (l10n) => l10n.amoledUltra,
        // Both AMOLED-only controls live under the theme row.
        (l10n) => l10n.ultraDim,
      ],
    ],
    groupLabel: (l10n) => l10n.settingsGroupAppearance,
    icon: Icons.dark_mode,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 1,
    id: 'language',
    title: (l10n) => l10n.settingsLanguage,
    valueLabels: [
      (l10n) => l10n.languageSystemDescription,
      (l10n) => l10n.languageJapanese,
      (l10n) => l10n.languageEnglish,
    ],
    groupLabel: (l10n) => l10n.settingsGroupAppearance,
    icon: Icons.language,
  ),
  // --- ターミナル表示（Terminal） ---
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 2,
    id: 'showCursor',
    title: (l10n) => l10n.settingsShowCursor,
    description: (l10n) => l10n.settingsShowCursorDescription,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.abc,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 3,
    id: 'openLinksDirectly',
    title: (l10n) => l10n.settingsOpenLinksDirectly,
    description: (l10n) => l10n.settingsOpenLinksDirectlyDescription,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.link,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 4,
    id: 'experimentalHerdrCaretPosition',
    title: (l10n) => l10n.settingsExperimentalHerdrCaretPositionTitle,
    description: (l10n) =>
        l10n.settingsExperimentalHerdrCaretPositionDescription,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.science,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 5,
    id: 'experimentalHerdrHyperlinks',
    title: (l10n) => l10n.settingsExperimentalHerdrHyperlinksTitle,
    description: (l10n) => l10n.settingsExperimentalHerdrHyperlinksDescription,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.science,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 6,
    id: 'adjustMode',
    title: (l10n) => l10n.settingsAdjustMode,
    valueLabels: [
      (l10n) => l10n.settingsAdjustModeAutoFit,
      (l10n) => l10n.settingsAdjustModeAutoResize,
      (l10n) => l10n.settingsAdjustModeNone,
    ],
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.tune,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 7,
    id: 'fontSize',
    title: (l10n) => l10n.settingsFontSize,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.text_fields,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 8,
    id: 'fontFamily',
    title: (l10n) => l10n.settingsFontFamily,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.font_download,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 9,
    id: 'minFontSize',
    title: (l10n) => l10n.settingsMinimumFontSize,
    groupLabel: (l10n) => l10n.settingsGroupTerminal,
    icon: Icons.format_size,
  ),
  // --- 画面（Screen） ---
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 10,
    id: 'keepScreenOn',
    title: (l10n) => l10n.settingsKeepScreenOn,
    description: (l10n) => l10n.settingsKeepScreenOnDescription,
    groupLabel: (l10n) => l10n.settingsGroupScreen,
    icon: Icons.brightness_high,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 11,
    id: 'screenOrientation',
    title: (l10n) => l10n.settingsScreenOrientation,
    valueLabels: [
      (l10n) => l10n.settingsOrientationPortrait,
      (l10n) => l10n.settingsOrientationLandscape,
      (l10n) => l10n.settingsOrientationAuto,
    ],
    groupLabel: (l10n) => l10n.settingsGroupScreen,
    icon: Icons.screen_rotation,
  ),
  SettingsSearchItem(
    category: SettingsCategory.display,
    orderInCategory: 12,
    id: 'maxRefreshRate',
    title: (l10n) => l10n.settingsMaxRefreshRate,
    valueLabels: [
      (l10n) => l10n.settingsRefreshRateAuto,
      (_) => '120 Hz',
      (_) => '90 Hz',
      (_) => '60 Hz',
    ],
    groupLabel: (l10n) => l10n.settingsGroupScreen,
    icon: Icons.speed,
  ),
];
