import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// テーマ選択ダイアログ
class ThemeDialog extends StatelessWidget {
  final bool isDarkMode;

  const ThemeDialog({super.key, required this.isDarkMode});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    return MuxSheet(
      title: l10n.themeTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: MuxSection(
        children: [
          MuxRow(
            title: l10n.themeDark,
            selected: isDarkMode,
            trailing: isDarkMode
                ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
                : null,
            onTap: () => Navigator.pop(context, true),
          ),
          MuxRow(
            title: l10n.themeLight,
            selected: !isDarkMode,
            trailing: !isDarkMode
                ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
                : null,
            onTap: () => Navigator.pop(context, false),
          ),
        ],
      ),
    );
  }
}
