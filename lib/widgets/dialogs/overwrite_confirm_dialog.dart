import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/sftp/overwrite_choice.dart';
import '../../theme/mux_tokens.dart';
import '../mux_button.dart';
import '../mux_press.dart';
import '../mux_sheet.dart';
import '../mux_switch.dart';

/// 上書き確認ダイアログの結果。
///
/// [choice] はユーザーが選択した [OverwriteChoice]。
/// [applyToAll] は batch モードで「全ファイルに適用」がチェックされた場合のみ true。
///
/// 呼び出し規約:
/// - null 許容: [showOverwriteConfirmDialog] の戻り値は null を返し得る
///   （barrier/back で dismiss = 操作中断）。
/// - 失敗: throw しない（結果値で返す）。
/// - sync/async: async。
/// - 副作用: ダイアログ表示のみ。決定の適用（上書き/リネーム実行等）は呼び出し側（#40/#41）の責務。
class OverwriteConfirmResult {
  const OverwriteConfirmResult({required this.choice, this.applyToAll = false});

  final OverwriteChoice choice;

  /// batch モードで「全ファイルに適用」がチェックされたか。
  ///
  /// 契約 C-8: applyToAll = 選択した choice を**残り全衝突**に適用する
  /// （skip+applyToAll = 以降の全衝突をスキップして転送継続／
  ///   rename+applyToAll = 全衝突を自動リネーム）。
  final bool applyToAll;
}

/// 上書き確認ダイアログを表示する helper 関数。
///
/// `lib/screens/settings/pickers/clear_host_keys_confirmation.dart` の
/// helper 関数方式（`showDialog<T>` + AlertDialog + context.l10n）を踏襲する。
///
/// 表示する選択肢は [mode] で切り替わる:
/// - [OverwriteDialogMode.batch]（#40 用）: 上書き / リネーム / スキップ
///   + [showApplyToAll] が true のとき「全ファイルに適用」チェックボックス。
/// - [OverwriteDialogMode.single]（#41 用）: 上書き / リネーム / キャンセル。
///
/// 呼び出し規約:
/// - 戻り値: 選択確定時は [OverwriteConfirmResult]、dismiss（barrier/back）時は **null**。
///   null = 操作中断（batch ではバッチ中断 / single ではキャンセルと同義・契約 C-8）。
/// - 副作用: ダイアログ表示のみ。決定の適用は呼び出し側の責務。
Future<OverwriteConfirmResult?> showOverwriteConfirmDialog(
  BuildContext context, {
  required String fileName,
  OverwriteDialogMode mode = OverwriteDialogMode.single,
  bool showApplyToAll = false,
}) {
  final l10n = context.l10n;
  final isBatch = mode == OverwriteDialogMode.batch;
  var applyToAll = false;

  return showMuxSheet<OverwriteConfirmResult>(
    context,
    builder: (sheetContext, controller) {
      return StatefulBuilder(
        builder: (dialogContext, setState) {
          final tokens = dialogContext.mux;
          void toggleApplyToAll() => setState(() => applyToAll = !applyToAll);
          final skipLabel = isBatch ? l10n.fileSkipAction : l10n.commonCancel;

          Widget actionButton({
            required String label,
            required VoidCallback onPressed,
            MuxButtonVariant variant = MuxButtonVariant.default_,
            double minHeight = 44,
          }) {
            return MuxButton(
              label: label,
              variant: variant,
              expanded: true,
              minHeight: minHeight,
              onPressed: onPressed,
            );
          }

          final foot = LayoutBuilder(
            builder: (context, constraints) {
              final textScale = MediaQuery.textScalerOf(
                context,
              ).scale(tokens.textSub.fontSize ?? 15);
              final stack = constraints.maxWidth < 300 || textScale > 18;
              final secondary = [
                Expanded(
                  child: actionButton(
                    label: skipLabel,
                    variant: MuxButtonVariant.quiet,
                    onPressed: () => controller.close(
                      OverwriteConfirmResult(
                        choice: isBatch
                            ? OverwriteChoice.skip
                            : OverwriteChoice.cancel,
                        applyToAll: isBatch ? applyToAll : false,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: actionButton(
                    label: l10n.fileRenameAction,
                    onPressed: () => controller.close(
                      OverwriteConfirmResult(
                        choice: OverwriteChoice.rename,
                        applyToAll: isBatch ? applyToAll : false,
                      ),
                    ),
                  ),
                ),
              ];
              final overwrite = actionButton(
                label: l10n.fileOverwriteAction,
                variant: MuxButtonVariant.primary,
                minHeight: 50,
                onPressed: () => controller.close(
                  OverwriteConfirmResult(
                    choice: OverwriteChoice.overwrite,
                    applyToAll: isBatch ? applyToAll : false,
                  ),
                ),
              );
              if (!stack) {
                return Row(
                  children: [
                    ...secondary,
                    const SizedBox(width: 8),
                    Expanded(child: overwrite),
                  ],
                );
              }
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(children: secondary),
                  const SizedBox(height: 8),
                  overwrite,
                ],
              );
            },
          );

          return MuxSheet(
            title: l10n.fileOverwriteTitle,
            showGrabber: false,
            foot: foot,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fileName,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: tokens.textBody,
                ),
                if (isBatch && showApplyToAll) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    container: true,
                    toggled: applyToAll,
                    label: l10n.fileApplyToAll,
                    onTap: toggleApplyToAll,
                    child: ExcludeSemantics(
                      child: MuxPress(
                        borderRadius: MuxRadii.rCtl,
                        onTap: toggleApplyToAll,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: MuxSizes.row,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              vertical: MuxSpacing.gapSm,
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.fileApplyToAll,
                                    style: tokens.textBody,
                                  ),
                                ),
                                const SizedBox(width: MuxSpacing.touchGap),
                                MuxSwitch(
                                  value: applyToAll,
                                  onChanged: (v) =>
                                      setState(() => applyToAll = v),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      );
    },
  );
}
