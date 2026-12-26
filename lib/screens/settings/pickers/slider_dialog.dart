import 'dart:ui' as ui;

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
  String valueSuffix = '',
}) async {
  final l10n = context.l10n;
  var current = value.clamp(min, max).toDouble();
  final divisions = (max - min).round();
  await showMuxSheet<void>(
    context,
    builder: (_, controller) => StatefulBuilder(
      builder: (sheetContext, setState) {
        final tokens = sheetContext.mux;
        return MuxSheet(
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
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                label: title,
                child: SliderTheme(
                  data: SliderTheme.of(sheetContext).copyWith(
                    activeTrackColor: tokens.accentFill,
                    inactiveTrackColor: tokens.fill3,
                    thumbColor: tokens.accentFill,
                    overlayColor: tokens.accentTintStrong,
                    trackHeight: 4,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 10,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 20,
                    ),
                    showValueIndicator: ShowValueIndicator.never,
                  ),
                  child: Slider(
                    value: current,
                    min: min,
                    max: max,
                    divisions: divisions > 0 ? divisions : null,
                    semanticFormatterCallback: (v) =>
                        '${v.round()}$valueSuffix',
                    onChanged: (v) => setState(() => current = v),
                  ),
                ),
              ),
              Text(
                '${current.round()}$valueSuffix',
                textAlign: TextAlign.center,
                style: tokens.textSub.copyWith(
                  color: tokens.t2,
                  fontFeatures: const [ui.FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
