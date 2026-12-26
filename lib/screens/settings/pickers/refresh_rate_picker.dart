import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 最大リフレッシュレート選択ダイアログ。
Future<void> showRefreshRatePicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final result = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsMaxRefreshRate,
    selected: current,
    choices: [
      MuxChoice(
        value: 'auto',
        label: l10n.settingsRefreshRateAuto,
        subtitle: l10n.settingsRefreshRateAutoDescription,
      ),
      MuxChoice(
        value: '120',
        label: '120 Hz',
        subtitle: l10n.settingsRefreshRateCap(120),
      ),
      MuxChoice(
        value: '90',
        label: '90 Hz',
        subtitle: l10n.settingsRefreshRateCap(90),
      ),
      MuxChoice(
        value: '60',
        label: '60 Hz',
        subtitle: l10n.settingsRefreshRateCap(60),
      ),
    ],
  );
  if (result != null) {
    await ref.read(settingsProvider.notifier).setRefreshRate(result);
  }
}
