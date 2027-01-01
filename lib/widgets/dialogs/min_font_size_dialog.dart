import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// 最小フォントサイズ選択ダイアログ
///
/// ターミナル自動フィット時の最小フォントサイズを選択する。
/// この値を下回る場合は水平スクロールが有効になる。
class MinFontSizeDialog extends StatefulWidget {
  final double currentSize;

  const MinFontSizeDialog({super.key, required this.currentSize});

  @override
  State<MinFontSizeDialog> createState() => _MinFontSizeDialogState();
}

class _MinFontSizeDialogState extends State<MinFontSizeDialog> {
  late double _selectedSize;

  // 最小フォントサイズの選択肢（6〜12pt）
  static const List<double> _minFontSizes = [6, 7, 8, 9, 10, 11, 12];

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
      title: l10n.minFontSizeTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(l10n.minFontSizeDescription, style: tokens.textMeta),
          ),
          MuxSection(
            children: [
              for (final size in _minFontSizes)
                MuxRow(
                  title: '${size.toInt()} pt',
                  selected: size == _selectedSize,
                  trailing: size == _selectedSize
                      ? Icon(
                          Icons.check_rounded,
                          size: 20,
                          color: tokens.accentInk,
                        )
                      : null,
                  onTap: () => Navigator.pop(context, size),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
