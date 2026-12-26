import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// フォントサイズ選択ダイアログ
class FontSizeDialog extends StatelessWidget {
  final double currentSize;

  const FontSizeDialog({super.key, required this.currentSize});

  static const List<double> _fontSizes = [10, 12, 14, 16, 18, 20];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return MuxSheet(
      title: l10n.fontSizeTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: MuxSection(
        dividerIndent: 28,
        children: [
          for (final size in _fontSizes)
            MuxRow(
              title: size.toInt().toString(),
              selected: size == currentSize,
              trailing: size == currentSize
                  ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
                  : null,
              onTap: () => Navigator.pop(context, size),
            ),
        ],
      ),
    );
  }
}
