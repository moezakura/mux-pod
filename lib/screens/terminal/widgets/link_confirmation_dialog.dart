import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';

/// OSC 8 リンクタップ時の確認モーダル。
///
/// `true` = 開く、`false` = キャンセル・スキャン外タップによる dismiss。
Future<bool> confirmExternalLink(BuildContext context, Uri uri) async {
  final result = await showMuxSheet<bool>(
    context,
    builder: (sheetContext, controller) {
      final tokens = sheetContext.mux;
      return MuxSheet(
        title: sheetContext.l10n.termLinkConfirmTitle,
        showGrabber: false,
        foot: Row(
          children: [
            Expanded(
              child: MuxButton(
                label: sheetContext.l10n.termLinkConfirmCancel,
                variant: MuxButtonVariant.quiet,
                minHeight: 50,
                onPressed: () => controller.close(false),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MuxButton(
                label: sheetContext.l10n.termLinkConfirmOpen,
                variant: MuxButtonVariant.primary,
                minHeight: 50,
                onPressed: () => controller.close(true),
              ),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SelectableText(
            uri.toString(),
            style: tokens.textSub.copyWith(color: tokens.t2),
          ),
        ),
      );
    },
  );
  return result ?? false;
}
