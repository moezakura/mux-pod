import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/terminal/terminal_font_styles.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// フォントファミリー選択ダイアログ
class FontFamilyDialog extends StatefulWidget {
  final String currentFamily;

  const FontFamilyDialog({super.key, required this.currentFamily});

  @override
  State<FontFamilyDialog> createState() => _FontFamilyDialogState();
}

class _FontFamilyDialogState extends State<FontFamilyDialog> {
  late String _selectedFamily;

  @override
  void initState() {
    super.initState();
    _selectedFamily = widget.currentFamily;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return MuxSheet(
      title: l10n.fontFamilyTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: MuxSection(
        children: [
          for (final family in TerminalFontStyles.supportedFontFamilies)
            MuxRow(
              leading: Text(
                'Aa',
                style: TerminalFontStyles.getTextStyle(
                  family,
                  fontSize: 12,
                  color: tokens.t2,
                ),
              ),
              title: family,
              subtitle: 'AaBbCc 012',
              selected: family == _selectedFamily,
              trailing: family == _selectedFamily
                  ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
                  : null,
              onTap: () => Navigator.pop(context, family),
            ),
        ],
      ),
    );
  }
}
