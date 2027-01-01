import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/settings_provider.dart';
import '../../../widgets/mux_sheet.dart';

/// 「自動」を表すシート内のsentinel値（プリセットに含まれない）。
const int _autoValue = 0;

/// SSH キープアライブのプローブタイムアウト選択シート（自動 / 5〜60 秒）。
///
/// 選択は `setKeepAliveTimeoutSeconds` 経由で SharedPreferences
/// （settings_keep_alive_timeout）へ永続化される。「自動」は null（未設定）。
Future<void> showKeepAliveTimeoutPicker(
  BuildContext context,
  WidgetRef ref,
  int? current,
) async {
  final l10n = context.l10n;
  final selected = await showMuxChoiceSheet<int>(
    context,
    title: l10n.settingsKeepAliveTimeout,
    selected: current ?? _autoValue,
    choices: [
      MuxChoice(
        value: _autoValue,
        label: l10n.settingsKeepAliveAuto,
        subtitle: l10n.settingsKeepAliveTimeoutDescription,
      ),
      for (final seconds in keepAliveTimeoutPresets)
        MuxChoice(
          value: seconds,
          label: l10n.settingsKeepAliveSeconds(seconds),
        ),
    ],
  );
  if (selected != null) {
    ref
        .read(settingsProvider.notifier)
        .setKeepAliveTimeoutSeconds(selected == _autoValue ? null : selected);
  }
}
