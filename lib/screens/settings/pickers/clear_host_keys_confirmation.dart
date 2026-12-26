import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/keychain/secure_storage.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_badge.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';
import '../../../widgets/mux_toast.dart';

/// SSHホスト鍵フィンガープリントを全て消去する（確認付き）。
///
/// サーバーのホスト鍵が変わった / 保存状態が壊れた場合の復旧手段。
/// アプリデータ全体を消すより軽く、次回接続でホスト鍵を再受諾できる。
Future<void> confirmClearHostKeys(BuildContext context) async {
  final l10n = context.l10n;
  final confirmed = await showMuxSheet<bool>(
    context,
    builder: (sheetContext, controller) => MuxSheet(
      title: l10n.settingsClearHostKeysDialogTitle,
      showGrabber: false,
      scrollable: true,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.settingsClearHostKeysCancelAction,
              variant: MuxButtonVariant.quiet,
              onPressed: () => controller.close(false),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.settingsClearHostKeysConfirmAction,
              variant: MuxButtonVariant.danger,
              minHeight: 50,
              onPressed: () => controller.close(true),
            ),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.only(bottom: MuxSpacing.gapSm),
        child: Text(
          l10n.settingsClearHostKeysDialogBody,
          style: sheetContext.mux.textSub.copyWith(color: sheetContext.mux.t2),
        ),
      ),
    ),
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
