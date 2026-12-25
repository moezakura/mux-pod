import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// リサイズプリセット選択シート。
Future<void> showResizePresetPicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final selected = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsResizePreset,
    selected: current,
    choices: [
      for (final entry in [
        ('original', l10n.settingsResizePresetOriginal),
        ('small', l10n.settingsResizePresetSmall(480)),
        ('medium', l10n.settingsResizePresetMedium(1080)),
        ('large', l10n.settingsResizePresetLarge(1920)),
        ('custom', l10n.settingsResizePresetCustom),
      ])
        MuxChoice(value: entry.$1, label: entry.$2),
    ],
  );
  if (selected != null) {
    ref.read(settingsProvider.notifier).setImageResizePreset(selected);
  }
}
