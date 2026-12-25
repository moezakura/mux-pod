import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// フォントサイズ選択ダイアログ
class FontSizeDialog extends StatefulWidget {
  final double currentSize;

  const FontSizeDialog({super.key, required this.currentSize});

  @override
  State<FontSizeDialog> createState() => _FontSizeDialogState();
}

class _FontSizeDialogState extends State<FontSizeDialog> {
  late double _selectedSize;

  static const List<double> _fontSizes = [10, 12, 14, 16, 18, 20];

  @override
  void initState() {
    super.initState();
    _selectedSize = widget.currentSize;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return MuxSheet(
      title: l10n.fontSizeTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: MuxSection(
        children: [
          for (final size in _fontSizes)
            MuxRow(
              title: size.toInt().toString(),
              selected: size == _selectedSize,
              trailing: size == _selectedSize
                  ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
                  : null,
              onTap: () => Navigator.pop(context, size),
            ),
        ],
      ),
    );
  }
}
