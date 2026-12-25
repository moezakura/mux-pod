import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';
import '../../../widgets/mux_text_field.dart';

/// テキスト入力ダイアログ（任意文字列）。
Future<void> showTextInputDialog(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required String currentValue,
  String? hint,
  required void Function(String) onSave,
}) async {
  final l10n = context.l10n;
  final controller = TextEditingController(text: currentValue);
  await showMuxSheet<void>(
    context,
    builder: (_, sheetController) => MuxSheet(
      title: title,
      showGrabber: false,
      scrollable: false,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.commonCancel,
              variant: MuxButtonVariant.quiet,
              onPressed: () => sheetController.close(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.commonSave,
              variant: MuxButtonVariant.primary,
              minHeight: 50,
              onPressed: () {
                onSave(controller.text.trim());
                sheetController.close();
              },
            ),
          ),
        ],
      ),
      child: MuxTextField(controller: controller, hintText: hint),
    ),
  );
}

/// 数値入力ダイアログ。
Future<void> showNumberInputDialog(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required int currentValue,
  required void Function(int) onSave,
}) async {
  final l10n = context.l10n;
  final controller = TextEditingController(text: currentValue.toString());
  await showMuxSheet<void>(
    context,
    builder: (_, sheetController) => MuxSheet(
      title: title,
      showGrabber: false,
      scrollable: false,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: l10n.commonCancel,
              variant: MuxButtonVariant.quiet,
              onPressed: () => sheetController.close(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: l10n.commonSave,
              variant: MuxButtonVariant.primary,
              minHeight: 50,
              onPressed: () {
                final v = int.tryParse(controller.text.trim());
                if (v != null) onSave(v);
                sheetController.close();
              },
            ),
          ),
        ],
      ),
      child: MuxTextField(
        controller: controller,
        keyboardType: TextInputType.number,
      ),
    ),
  );
}
