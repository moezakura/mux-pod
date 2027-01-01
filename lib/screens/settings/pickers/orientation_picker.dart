import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 画面向き選択ダイアログ。
Future<void> showOrientationPicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final result = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsScreenOrientation,
    selected: current,
    choices: [
      MuxChoice(
        value: 'auto',
        label: l10n.settingsOrientationAuto,
        subtitle: l10n.settingsOrientationAutoDescription,
      ),
      MuxChoice(
        value: 'portrait',
        label: l10n.settingsOrientationPortrait,
        subtitle: l10n.settingsOrientationPortraitDescription,
      ),
      MuxChoice(
        value: 'landscape',
        label: l10n.settingsOrientationLandscape,
        subtitle: l10n.settingsOrientationLandscapeDescription,
      ),
    ],
  );
  if (result != null) {
    await ref.read(settingsProvider.notifier).setScreenOrientation(result);
  }
}
