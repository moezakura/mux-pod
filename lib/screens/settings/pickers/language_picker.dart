import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 言語設定ピッカー: System / 日本語 / English の3択。
Future<void> showLanguagePicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final result = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsLanguage,
    selected: current,
    choices: [
      MuxChoice(
        value: 'system',
        label: l10n.languageSystem,
        subtitle: l10n.languageSystemDescription,
      ),
      MuxChoice(value: 'ja', label: l10n.languageJapanese),
      MuxChoice(value: 'en', label: l10n.languageEnglish),
    ],
  );
  if (result != null) {
    await ref.read(settingsProvider.notifier).setLanguage(result);
  }
}
