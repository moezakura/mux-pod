import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 調整モード選択ダイアログ。
Future<void> showAdjustModePicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final result = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsAdjustMode,
    selected: current,
    choices: [
      MuxChoice(
        value: 'none',
        label: l10n.settingsAdjustModeNone,
        subtitle: l10n.settingsAdjustModeNoneDescription,
      ),
      MuxChoice(
        value: 'autoFit',
        label: l10n.settingsAdjustModeAutoFit,
        subtitle: l10n.settingsAdjustModeAutoFitDescription,
      ),
      MuxChoice(
        value: 'autoResize',
        label: l10n.settingsAdjustModeAutoResize,
        subtitle: l10n.settingsAdjustModeAutoResizeDescription,
      ),
    ],
  );
  if (result != null) {
    await ref.read(settingsProvider.notifier).setAdjustMode(result);
  }
}
