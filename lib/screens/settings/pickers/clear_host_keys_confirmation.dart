import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/keychain/secure_storage.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_sheet.dart';
import '../../../widgets/mux_toast.dart';

/// SSHホスト鍵フィンガープリントを全て消去する（確認付き）。
///
/// サーバーのホスト鍵が変わった / 保存状態が壊れた場合の復旧手段。
/// アプリデータ全体を消すより軽く、次回接続でホスト鍵を再受諾できる。
Future<void> confirmClearHostKeys(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showMuxConfirm(
    context,
    title: l10n.settingsClearHostKeysDialogTitle,
    message: l10n.settingsClearHostKeysDialogBody,
    confirmLabel: l10n.settingsClearHostKeysConfirmAction,
    cancelLabel: l10n.settingsClearHostKeysCancelAction,
    destructive: true,
  );
  if (confirmed != true) return;

  // 削除は mounted チェックより前に走らせる: 画面が閉じても確認済みの意図は実行する。
  String message;
  var tone = MuxTone.ok;
  try {
    await SecureStorageService().deleteAllHostKeyFingerprints();
    message = l10n.settingsClearHostKeysDone;
  } catch (e) {
    // 例外詳細はユーザーに露出させずログへ流す。
    debugPrint('clearAllHostKeys failed: $e');
    message = l10n.settingsClearHostKeysFailed;
    tone = MuxTone.bad;
  }
  if (!context.mounted) return;
  showMuxToast(context, message: message, tone: tone);
}
