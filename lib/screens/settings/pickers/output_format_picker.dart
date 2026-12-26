import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 出力フォーマットの表示ラベル（保存値 → ローカライズ済みラベル）。
String imageOutputFormatLabel(AppLocalizations l10n, String value) =>
    switch (value) {
      'original' => l10n.imgTransferFormatOriginal,
      'png' => 'PNG',
      'jpeg' => 'JPEG',
      _ => value,
    };

/// 出力フォーマット（Original / PNG / JPEG）選択シート。
Future<void> showOutputFormatPicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final selected = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsOutputFormat,
    selected: current,
    choices: [
      for (final format in ['original', 'png', 'jpeg'])
        MuxChoice(value: format, label: imageOutputFormatLabel(l10n, format)),
    ],
  );
  if (selected != null) {
    ref.read(settingsProvider.notifier).setImageOutputFormat(selected);
  }
}
