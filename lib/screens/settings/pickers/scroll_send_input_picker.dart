import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// Scroll Send Input 選択ダイアログ。
Future<void> showScrollSendInputPicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final result = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsScrollSendInput,
    selected: current,
    choices: [
      MuxChoice(
        value: 'wheel',
        label: l10n.settingsScrollSendPickWheel,
        subtitle: l10n.settingsScrollSendPickWheelDesc,
      ),
      MuxChoice(
        value: 'key',
        label: l10n.settingsScrollSendPickKey,
        subtitle: l10n.settingsScrollSendPickKeyDesc,
      ),
    ],
  );
  if (result != null) {
    await ref.read(settingsProvider.notifier).setScrollSendInput(result);
  }
}
