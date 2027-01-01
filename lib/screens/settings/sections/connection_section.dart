import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_switch.dart';
import 'background_power_section.dart';
import '../pickers/clear_host_keys_confirmation.dart';
import '../pickers/conflict_policy_picker.dart';
import '../pickers/keep_alive_timeout_picker.dart';
import '../pickers/output_format_picker.dart';
import '../pickers/resize_preset_picker.dart';
import '../pickers/slider_dialog.dart';
import '../pickers/text_input_dialog.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';
import '../settings_row_keys.dart';
import '../widgets/settings_section_header.dart';

/// Connection（接続と転送）カテゴリ: 画像転送グループ + SSH グループ + Clear SSH Host Keys（フラット）。
class ConnectionSection extends ConsumerWidget {
  const ConnectionSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final l10n = context.l10n;
    final sshKeepAliveSeconds = settings.keepAliveTimeoutSeconds;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SettingsGroup(
          title: l10n.settingsGroupImageTransfer,
          children: [
            MuxRow(
              key: settingsRowKey('imageRemotePath'),
              leading: const Icon(Icons.folder),
              title: l10n.settingsRemotePath,
              subtitle: settings.imageRemotePath,
              showChevron: true,
              onTap: () => showTextInputDialog(
                context,
                ref,
                title: l10n.settingsRemotePath,
                currentValue: settings.imageRemotePath,
                onSave: (v) =>
                    ref.read(settingsProvider.notifier).setImageRemotePath(v),
              ),
            ),
            MuxRow(
              key: settingsRowKey('imageOutputFormat'),
              leading: const Icon(Icons.image),
              title: l10n.settingsOutputFormat,
              subtitle: imageOutputFormatLabel(
                l10n,
                settings.imageOutputFormat,
              ),
              showChevron: true,
              onTap: () => showOutputFormatPicker(
                context,
                ref,
                settings.imageOutputFormat,
              ),
            ),
            if (settings.imageOutputFormat == 'jpeg')
              MuxRow(
                key: settingsRowKey('imageJpegQuality'),
                leading: const Icon(Icons.high_quality),
                title: l10n.settingsJpegQuality,
                subtitle: '${settings.imageJpegQuality}%',
                showChevron: true,
                onTap: () => showSliderDialog(
                  context,
                  ref,
                  title: l10n.settingsJpegQuality,
                  value: settings.imageJpegQuality.toDouble(),
                  min: 1,
                  max: 100,
                  valueSuffix: '%',
                  onSave: (v) => ref
                      .read(settingsProvider.notifier)
                      .setImageJpegQuality(v.round()),
                ),
              ),
            MuxRow(
              key: settingsRowKey('imageResize'),
              leading: const Icon(Icons.photo_size_select_large),
              title: l10n.settingsResize,
              subtitle: imageResizePresetLabel(
                l10n,
                settings.imageResizePreset,
              ),
              showChevron: true,
              onTap: () => showResizePresetPicker(
                context,
                ref,
                settings.imageResizePreset,
              ),
            ),
            if (settings.imageResizePreset == 'custom') ...[
              MuxRow(
                key: settingsRowKey('imageMaxWidth'),
                leading: const SizedBox(width: 20),
                title: l10n.settingsMaxWidth,
                subtitle: '${settings.imageMaxWidth}px',
                showChevron: true,
                onTap: () => showNumberInputDialog(
                  context,
                  ref,
                  title: l10n.settingsMaxWidth,
                  currentValue: settings.imageMaxWidth,
                  onSave: (v) =>
                      ref.read(settingsProvider.notifier).setImageMaxWidth(v),
                ),
              ),
              MuxRow(
                key: settingsRowKey('imageMaxHeight'),
                leading: const SizedBox(width: 20),
                title: l10n.settingsMaxHeight,
                subtitle: '${settings.imageMaxHeight}px',
                showChevron: true,
                onTap: () => showNumberInputDialog(
                  context,
                  ref,
                  title: l10n.settingsMaxHeight,
                  currentValue: settings.imageMaxHeight,
                  onSave: (v) =>
                      ref.read(settingsProvider.notifier).setImageMaxHeight(v),
                ),
              ),
            ],
            MuxRow(
              key: settingsRowKey('imagePathFormat'),
              leading: const Icon(Icons.text_format),
              title: l10n.settingsPathFormat,
              subtitle: settings.imagePathFormat,
              showChevron: true,
              onTap: () => showTextInputDialog(
                context,
                ref,
                title: l10n.settingsPathFormat,
                currentValue: settings.imagePathFormat,
                hint: l10n.settingsPathFormatHint('{path}'),
                onSave: (v) =>
                    ref.read(settingsProvider.notifier).setImagePathFormat(v),
              ),
            ),
            MuxRow(
              key: settingsRowKey('imageAutoEnter'),
              leading: const Icon(Icons.keyboard_return),
              title: l10n.settingsAutoEnter,
              subtitle: l10n.settingsAutoEnterDescription,
              trailing: MuxSwitch(
                value: settings.imageAutoEnter,
                semanticLabel: l10n.settingsAutoEnter,
                onChanged: (v) =>
                    ref.read(settingsProvider.notifier).setImageAutoEnter(v),
              ),
            ),
            MuxRow(
              key: settingsRowKey('imageBracketedPaste'),
              leading: const Icon(Icons.paste),
              title: l10n.settingsBracketedPaste,
              subtitle: l10n.settingsBracketedPasteDescription,
              trailing: MuxSwitch(
                value: settings.imageBracketedPaste,
                semanticLabel: l10n.settingsBracketedPaste,
                onChanged: (v) => ref
                    .read(settingsProvider.notifier)
                    .setImageBracketedPaste(v),
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupFileTransfer,
          children: [
            MuxRow(
              key: settingsRowKey('uploadConflictPolicy'),
              leading: const Icon(Icons.rule),
              title: l10n.settingsUploadConflictPolicy,
              subtitle: switch (settings.uploadConflictPolicy) {
                TransferConflictPolicy.prompt =>
                  l10n.settingsUploadConflictPrompt,
                TransferConflictPolicy.autoRename =>
                  l10n.settingsUploadConflictAutoRename,
              },
              showChevron: true,
              onTap: () => showConflictPolicyPicker(
                context,
                ref,
                settings.uploadConflictPolicy,
              ),
            ),
            MuxRow(
              key: settingsRowKey('uploadConcurrency'),
              leading: const Icon(Icons.call_split),
              title: l10n.settingsUploadConcurrency,
              subtitle: '${settings.uploadConcurrency}',
              showChevron: true,
              onTap: () => showNumberInputDialog(
                context,
                ref,
                title: l10n.settingsUploadConcurrency,
                currentValue: settings.uploadConcurrency,
                onSave: (v) =>
                    ref.read(settingsProvider.notifier).setUploadConcurrency(v),
              ),
            ),
            MuxRow(
              key: settingsRowKey('uploadChunkSize'),
              leading: const Icon(Icons.memory),
              title: l10n.settingsUploadChunkSize,
              subtitle: '${settings.uploadChunkKb} KB',
              showChevron: true,
              onTap: () => showNumberInputDialog(
                context,
                ref,
                title: l10n.settingsUploadChunkSize,
                currentValue: settings.uploadChunkKb,
                onSave: (v) =>
                    ref.read(settingsProvider.notifier).setUploadChunkKb(v),
              ),
            ),
          ],
        ),
        SettingsGroup(
          title: l10n.settingsGroupSsh,
          children: [
            MuxRow(
              key: settingsRowKey('keepAliveTimeout'),
              leading: const Icon(Icons.timer_outlined),
              title: l10n.settingsKeepAliveTimeout,
              subtitle: sshKeepAliveSeconds == null
                  ? l10n.settingsKeepAliveAuto
                  : l10n.settingsKeepAliveSeconds(sshKeepAliveSeconds),
              showChevron: true,
              onTap: () =>
                  showKeepAliveTimeoutPicker(context, ref, sshKeepAliveSeconds),
            ),
          ],
        ),
        SettingsGroup(
          children: [
            MuxRow(
              key: settingsRowKey('clearHostKeys'),
              leading: const Icon(Icons.key_off),
              title: l10n.settingsClearHostKeys,
              subtitle: l10n.settingsClearHostKeysDescription,
              showChevron: true,
              onTap: () => confirmClearHostKeys(context),
            ),
          ],
        ),
        const BackgroundPowerSection(),
      ],
    );
  }
}

/// Connection セクションの検索 descriptor（全10項目）。
///
/// 画像転送9項目はグループ「画像転送」（Image Transfer）に属し、
/// Clear SSH Host Keys はフラット（1項目グループの階層過剰回避・A2）。
/// JPEG Quality / Resize はゲート項目ではなく、ピッカー値は静的選択肢のみ。
final List<SettingsSearchItem> connectionSearchDescriptors = [
  ...backgroundPowerSearchDescriptors,
  // --- 画像転送（Image Transfer） ---
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 0,
    id: 'imageRemotePath',
    title: (l10n) => l10n.settingsRemotePath,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.folder,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 1,
    id: 'imageOutputFormat',
    title: (l10n) => l10n.settingsOutputFormat,
    valueLabels: [
      (l10n) => imageOutputFormatLabel(l10n, 'original'),
      (l10n) => imageOutputFormatLabel(l10n, 'png'),
      (l10n) => imageOutputFormatLabel(l10n, 'jpeg'),
    ],
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.image,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 2,
    id: 'imageJpegQuality',
    title: (l10n) => l10n.settingsJpegQuality,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.high_quality,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 3,
    id: 'imageResize',
    title: (l10n) => l10n.settingsResize,
    valueLabels: [
      (l10n) => imageResizePresetLabel(l10n, 'original'),
      (l10n) => imageResizePresetLabel(l10n, 'small'),
      (l10n) => imageResizePresetLabel(l10n, 'medium'),
      (l10n) => imageResizePresetLabel(l10n, 'large'),
      (l10n) => imageResizePresetLabel(l10n, 'custom'),
    ],
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.photo_size_select_large,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 4,
    id: 'imageMaxWidth',
    title: (l10n) => l10n.settingsMaxWidth,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.open_in_full,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 5,
    id: 'imageMaxHeight',
    title: (l10n) => l10n.settingsMaxHeight,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.open_in_full,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 6,
    id: 'imagePathFormat',
    title: (l10n) => l10n.settingsPathFormat,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.text_format,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 7,
    id: 'imageAutoEnter',
    title: (l10n) => l10n.settingsAutoEnter,
    description: (l10n) => l10n.settingsAutoEnterDescription,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.keyboard_return,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 8,
    id: 'imageBracketedPaste',
    title: (l10n) => l10n.settingsBracketedPaste,
    description: (l10n) => l10n.settingsBracketedPasteDescription,
    groupLabel: (l10n) => l10n.settingsGroupImageTransfer,
    icon: Icons.paste,
  ),
  // --- ファイル転送（File Transfer・#41） ---
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 9,
    id: 'uploadConflictPolicy',
    title: (l10n) => l10n.settingsUploadConflictPolicy,
    valueLabels: [
      (l10n) => l10n.settingsUploadConflictPrompt,
      (l10n) => l10n.settingsUploadConflictAutoRename,
    ],
    groupLabel: (l10n) => l10n.settingsGroupFileTransfer,
    icon: Icons.rule,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 10,
    id: 'uploadConcurrency',
    title: (l10n) => l10n.settingsUploadConcurrency,
    groupLabel: (l10n) => l10n.settingsGroupFileTransfer,
    icon: Icons.call_split,
  ),
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 11,
    id: 'uploadChunkSize',
    title: (l10n) => l10n.settingsUploadChunkSize,
    groupLabel: (l10n) => l10n.settingsGroupFileTransfer,
    icon: Icons.memory,
  ),
  // --- SSH（SSH） ---
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 12,
    id: 'keepAliveTimeout',
    title: (l10n) => l10n.settingsKeepAliveTimeout,
    description: (l10n) => l10n.settingsKeepAliveTimeoutDescription,
    valueLabels: [
      (l10n) => l10n.settingsKeepAliveAuto,
      for (final seconds in keepAliveTimeoutPresets)
        (l10n) => l10n.settingsKeepAliveSeconds(seconds),
    ],
    groupLabel: (l10n) => l10n.settingsGroupSsh,
    icon: Icons.timer_outlined,
  ),
  // --- フラット（1項目グループ回避・A2） ---
  SettingsSearchItem(
    category: SettingsCategory.connection,
    orderInCategory: 13,
    id: 'clearHostKeys',
    title: (l10n) => l10n.settingsClearHostKeys,
    description: (l10n) => l10n.settingsClearHostKeysDescription,
    icon: Icons.key_off,
  ),
];
