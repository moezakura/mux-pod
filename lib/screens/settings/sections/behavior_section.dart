import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_switch.dart';
import '../../custom_keys/custom_keys_screen.dart';
import '../pickers/overlay_position_picker.dart';
import '../pickers/scroll_send_input_picker.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';
import '../settings_row_keys.dart';
import '../widgets/settings_section_header.dart';

bool behaviorShowsCjkMode(TargetPlatform platform) =>
    platform == TargetPlatform.iOS;

List<SettingsSearchItem> behaviorSearchItemsFor(TargetPlatform platform) => [
  for (final item in behaviorSearchDescriptors)
    if (item.id != 'cjkMode' || behaviorShowsCjkMode(platform)) item,
];

/// Behavior（操作）カテゴリ: キーオーバーレイ / 入力 / スクロール送信 の3グループ + フラット。
///
/// - wheelSendVerifiedProvider / settingsScrollSendUnverifiedNote を同梱（L3/D15）。
/// - CJK Mode の iOS 判定は `Theme.of(context).platform` を維持（M6/D12）。
class BehaviorSection extends ConsumerWidget {
  const BehaviorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = context.l10n;
    final tokens = context.mux;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.settingsGroupKeyOverlay,
          children: [
            MuxRow(
              key: settingsRowKey('keyOverlay'),
              leading: const Icon(Icons.visibility),
              title: l10n.settingsKeyOverlay,
              subtitle: l10n.settingsKeyOverlayDescription,
              trailing: MuxSwitch(
                value: settings.showKeyOverlay,
                semanticLabel: l10n.settingsKeyOverlay,
                onChanged: (value) {
                  ref.read(settingsProvider.notifier).setShowKeyOverlay(value);
                },
              ),
            ),
            if (settings.showKeyOverlay) ...[
              MuxRow(
                key: settingsRowKey('modifierKeys'),
                leading: const Icon(Icons.keyboard),
                title: l10n.settingsModifierKeys,
                subtitle: l10n.settingsModifierKeysDescription,
                trailing: MuxSwitch(
                  value: settings.keyOverlayModifier,
                  semanticLabel: l10n.settingsModifierKeys,
                  onChanged: (value) {
                    ref
                        .read(settingsProvider.notifier)
                        .setKeyOverlayModifier(value);
                  },
                ),
              ),
              MuxRow(
                key: settingsRowKey('specialKeys'),
                leading: const Icon(Icons.space_bar),
                title: l10n.settingsSpecialKeys,
                subtitle: l10n.settingsSpecialKeysDescription,
                trailing: MuxSwitch(
                  value: settings.keyOverlaySpecial,
                  semanticLabel: l10n.settingsSpecialKeys,
                  onChanged: (value) {
                    ref
                        .read(settingsProvider.notifier)
                        .setKeyOverlaySpecial(value);
                  },
                ),
              ),
              MuxRow(
                key: settingsRowKey('arrowKeys'),
                leading: const Icon(Icons.arrow_upward),
                title: l10n.settingsArrowKeys,
                subtitle: l10n.settingsArrowKeysDescription,
                trailing: MuxSwitch(
                  value: settings.keyOverlayArrow,
                  semanticLabel: l10n.settingsArrowKeys,
                  onChanged: (value) {
                    ref
                        .read(settingsProvider.notifier)
                        .setKeyOverlayArrow(value);
                  },
                ),
              ),
              MuxRow(
                key: settingsRowKey('shortcutKeys'),
                leading: const Icon(Icons.shortcut),
                title: l10n.settingsShortcutKeys,
                subtitle: l10n.settingsShortcutKeysDescription,
                trailing: MuxSwitch(
                  value: settings.keyOverlayShortcut,
                  semanticLabel: l10n.settingsShortcutKeys,
                  onChanged: (value) {
                    ref
                        .read(settingsProvider.notifier)
                        .setKeyOverlayShortcut(value);
                  },
                ),
              ),
              MuxRow(
                key: settingsRowKey('overlayPosition'),
                leading: const Icon(Icons.place),
                title: l10n.settingsOverlayPosition,
                subtitle: switch (settings.keyOverlayPosition) {
                  'center' => l10n.settingsOverlayPositionCenter,
                  'belowHeader' => l10n.settingsOverlayPositionBelowHeader,
                  _ => l10n.settingsOverlayPositionAboveKeyboard,
                },
                showChevron: true,
                onTap: () => showOverlayPositionPicker(
                  context,
                  ref,
                  settings.keyOverlayPosition,
                ),
              ),
            ],
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupInput,
          children: [
            MuxRow(
              key: settingsRowKey('customButtons'),
              leading: const Icon(Icons.apps),
              title: l10n.settingsCustomButtons,
              subtitle: l10n.settingsCustomButtonsDescription,
              showChevron: true,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CustomKeysScreen()),
              ),
            ),
            // CJK Mode is shown on iOS only (legacy IME workaround).
            if (behaviorShowsCjkMode(Theme.of(context).platform))
              MuxRow(
                key: settingsRowKey('cjkMode'),
                leading: const Icon(Icons.translate),
                title: l10n.settingsCjkMode,
                subtitle: l10n.settingsCjkModeDescription,
                trailing: MuxSwitch(
                  value: settings.cjkMode,
                  semanticLabel: l10n.settingsCjkMode,
                  onChanged: (value) {
                    ref.read(settingsProvider.notifier).setCjkMode(value);
                  },
                ),
              ),
            MuxRow(
              key: settingsRowKey('keepKeyboardOnEnter'),
              leading: const Icon(Icons.keyboard),
              title: l10n.settingsKeepKeyboardOnEnter,
              subtitle: l10n.settingsKeepKeyboardOnEnterDescription,
              trailing: MuxSwitch(
                value: settings.keepKeyboardOnEnter,
                semanticLabel: l10n.settingsKeepKeyboardOnEnter,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setKeepKeyboardOnEnter(value);
                },
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupScrollSend,
          children: [
            // inventory: SETTINGS-UI-INPUT-001
            MuxRow(
              key: settingsRowKey('scrollSendInput'),
              leading: const Icon(Icons.mouse),
              title: l10n.settingsScrollSendInput,
              subtitle: _scrollSendInputLabel(l10n, settings.scrollSendInput),
              showChevron: true,
              onTap: () => showScrollSendInputPicker(
                context,
                ref,
                settings.scrollSendInput,
              ),
            ),
            // inventory: SETTINGS-UI-INPUT-NOTE-001
            if (!ref.watch(wheelSendVerifiedProvider))
              Padding(
                padding: const EdgeInsets.fromLTRB(28, 0, 24, 12),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: tokens.warnInk),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.settingsScrollSendUnverifiedNote,
                        style: tokens.textCap.copyWith(color: tokens.warnInk),
                      ),
                    ),
                  ],
                ),
              ),
            // inventory: SETTINGS-UI-INVERT-001
            MuxRow(
              key: settingsRowKey('invertScrollSendDirection'),
              leading: const Icon(Icons.swipe),
              title: l10n.settingsInvertScrollSendDirection,
              subtitle: l10n.settingsInvertScrollSendDirectionDesc,
              trailing: MuxSwitch(
                value: settings.invertScrollSendDirection,
                semanticLabel: l10n.settingsInvertScrollSendDirection,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setInvertScrollSendDirection(value);
                },
              ),
            ),
            // inventory: SETTINGS-UI-AUTO-FIT-ZOOM-001
            MuxRow(
              key: settingsRowKey('autoFitZoomOnScrollSend'),
              leading: const Icon(Icons.zoom_out_map),
              title: l10n.settingsAutoFitZoomOnScrollSend,
              subtitle: l10n.settingsAutoFitZoomOnScrollSendDesc,
              trailing: MuxSwitch(
                value: settings.autoFitZoomOnScrollSend,
                semanticLabel: l10n.settingsAutoFitZoomOnScrollSend,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setAutoFitZoomOnScrollSend(value);
                },
              ),
            ),
          ],
        ),
        SettingsGroup(
          children: [
            MuxRow(
              key: settingsRowKey('invertPaneNavigation'),
              leading: const Icon(Icons.swipe),
              title: l10n.settingsInvertPaneNavigation,
              subtitle: l10n.settingsInvertPaneNavigationDescription,
              trailing: MuxSwitch(
                value: settings.invertPaneNavigation,
                semanticLabel: l10n.settingsInvertPaneNavigation,
                onChanged: (value) {
                  ref
                      .read(settingsProvider.notifier)
                      .setInvertPaneNavigation(value);
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  String _scrollSendInputLabel(AppLocalizations l10n, String value) {
    switch (value) {
      case 'key':
        return l10n.settingsScrollSendInputKey;
      default:
        return l10n.settingsScrollSendInputWheel;
    }
  }
}

/// Behavior セクションの検索 descriptor（全13項目・3グループ+フラット1）。
///
/// CJK Mode は iOS 限定表示だが、設定として有効な項目のため検索対象に含める（DR-10 と同趣旨）。
final List<SettingsSearchItem> behaviorSearchDescriptors = [
  // --- キーオーバーレイ（Key Overlay） ---
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 0,
    id: 'keyOverlay',
    title: (l10n) => l10n.settingsKeyOverlay,
    description: (l10n) => l10n.settingsKeyOverlayDescription,
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.visibility,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 1,
    id: 'modifierKeys',
    title: (l10n) => l10n.settingsModifierKeys,
    description: (l10n) => l10n.settingsModifierKeysDescription,
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.keyboard,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 2,
    id: 'specialKeys',
    title: (l10n) => l10n.settingsSpecialKeys,
    description: (l10n) => l10n.settingsSpecialKeysDescription,
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.space_bar,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 3,
    id: 'arrowKeys',
    title: (l10n) => l10n.settingsArrowKeys,
    description: (l10n) => l10n.settingsArrowKeysDescription,
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.arrow_upward,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 4,
    id: 'shortcutKeys',
    title: (l10n) => l10n.settingsShortcutKeys,
    description: (l10n) => l10n.settingsShortcutKeysDescription,
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.shortcut,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 5,
    id: 'overlayPosition',
    title: (l10n) => l10n.settingsOverlayPosition,
    valueLabels: [
      (l10n) => l10n.settingsOverlayPositionAboveKeyboard,
      (l10n) => l10n.settingsOverlayPositionCenter,
      (l10n) => l10n.settingsOverlayPositionBelowHeader,
    ],
    groupLabel: (l10n) => l10n.settingsGroupKeyOverlay,
    icon: Icons.place,
  ),
  // --- 入力（Input） ---
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 6,
    id: 'customButtons',
    title: (l10n) => l10n.settingsCustomButtons,
    description: (l10n) => l10n.settingsCustomButtonsDescription,
    groupLabel: (l10n) => l10n.settingsGroupInput,
    icon: Icons.apps,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 7,
    id: 'cjkMode',
    title: (l10n) => l10n.settingsCjkMode,
    description: (l10n) => l10n.settingsCjkModeDescription,
    groupLabel: (l10n) => l10n.settingsGroupInput,
    icon: Icons.translate,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 8,
    id: 'keepKeyboardOnEnter',
    title: (l10n) => l10n.settingsKeepKeyboardOnEnter,
    description: (l10n) => l10n.settingsKeepKeyboardOnEnterDescription,
    groupLabel: (l10n) => l10n.settingsGroupInput,
    icon: Icons.keyboard,
  ),
  // --- スクロール送信（Scroll Send） ---
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 9,
    id: 'scrollSendInput',
    title: (l10n) => l10n.settingsScrollSendInput,
    valueLabels: [
      (l10n) => l10n.settingsScrollSendInputWheel,
      (l10n) => l10n.settingsScrollSendInputKey,
    ],
    groupLabel: (l10n) => l10n.settingsGroupScrollSend,
    icon: Icons.mouse,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 10,
    id: 'invertScrollSendDirection',
    title: (l10n) => l10n.settingsInvertScrollSendDirection,
    description: (l10n) => l10n.settingsInvertScrollSendDirectionDesc,
    groupLabel: (l10n) => l10n.settingsGroupScrollSend,
    icon: Icons.swipe,
  ),
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 11,
    id: 'autoFitZoomOnScrollSend',
    title: (l10n) => l10n.settingsAutoFitZoomOnScrollSend,
    description: (l10n) => l10n.settingsAutoFitZoomOnScrollSendDesc,
    groupLabel: (l10n) => l10n.settingsGroupScrollSend,
    icon: Icons.zoom_out_map,
  ),
  // --- フラット（グループなし） ---
  SettingsSearchItem(
    category: SettingsCategory.behavior,
    orderInCategory: 12,
    id: 'invertPaneNavigation',
    title: (l10n) => l10n.settingsInvertPaneNavigation,
    description: (l10n) => l10n.settingsInvertPaneNavigationDescription,
    icon: Icons.swipe,
  ),
];
