import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';

/// スライダー付きダイアログ（JPEG Quality 等）。
Future<void> showSliderDialog(
  BuildContext context,
  WidgetRef ref, {
  required String title,
  required double value,
  required double min,
  required double max,
  required void Function(double) onSave,
}) async {
  final l10n = context.l10n;
  var current = value;
  await showMuxSheet<void>(
    context,
    builder: (_, controller) => StatefulBuilder(
      builder: (sheetContext, setState) => MuxSheet(
        title: title,
        showGrabber: false,
        scrollable: false,
        foot: Row(
          children: [
            Expanded(
              child: MuxButton(
                label: l10n.commonCancel,
                variant: MuxButtonVariant.quiet,
                onPressed: () => controller.close(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: MuxButton(
                label: l10n.commonSave,
                variant: MuxButtonVariant.primary,
                minHeight: 50,
                onPressed: () {
                  onSave(current);
                  controller.close();
                },
              ),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Slider(
              value: current,
              min: min,
              max: max,
              onChanged: (v) => setState(() => current = v),
            ),
            Text('${current.round()}', style: sheetContext.mux.textSub),
          ],
        ),
      ),
    ),
  );
}
