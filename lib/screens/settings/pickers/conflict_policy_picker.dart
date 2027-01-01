import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// ファイル名衝突ポリシー（確認 / 自動リネーム）選択シート。
Future<void> showConflictPolicyPicker(
  BuildContext context,
  WidgetRef ref,
  TransferConflictPolicy current,
) async {
  final l10n = context.l10n;
  final selected = await showMuxChoiceSheet<TransferConflictPolicy>(
    context,
    title: l10n.settingsUploadConflictPolicy,
    selected: current,
    choices: [
      for (final policy in TransferConflictPolicy.values)
        MuxChoice(
          value: policy,
          label: switch (policy) {
            TransferConflictPolicy.prompt => l10n.settingsUploadConflictPrompt,
            TransferConflictPolicy.autoRename =>
              l10n.settingsUploadConflictAutoRename,
          },
        ),
    ],
  );
  if (selected != null) {
    ref.read(settingsProvider.notifier).setUploadConflictPolicy(selected);
  }
}
