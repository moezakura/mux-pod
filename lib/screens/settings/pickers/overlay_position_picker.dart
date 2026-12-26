import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// キーオーバーレイ位置選択シート（Above Keyboard / Center / Below Header）。
Future<void> showOverlayPositionPicker(
  BuildContext context,
  WidgetRef ref,
  String current,
) async {
  final l10n = context.l10n;
  final selected = await showMuxChoiceSheet<String>(
    context,
    title: l10n.settingsOverlayPosition,
    selected: current,
    choices: [
      MuxChoice(
        value: 'aboveKeyboard',
        label: l10n.settingsOverlayPositionAboveKeyboard,
      ),
      MuxChoice(value: 'center', label: l10n.settingsOverlayPositionCenter),
      MuxChoice(
        value: 'belowHeader',
        label: l10n.settingsOverlayPositionBelowHeader,
      ),
    ],
  );
  if (selected != null) {
    ref.read(settingsProvider.notifier).setKeyOverlayPosition(selected);
  }
}
