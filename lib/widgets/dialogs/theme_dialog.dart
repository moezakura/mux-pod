import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/settings_state.dart';
import '../../theme/mux_tokens.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

/// テーマ選択ダイアログ
class ThemeDialog extends StatelessWidget {
  final AppThemeMode currentMode;

  const ThemeDialog({super.key, required this.currentMode});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final tokens = context.mux;
    Widget? check(AppThemeMode mode) => currentMode == mode
        ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
        : null;

    return MuxSheet(
      title: l10n.themeTitle,
      cancelLabel: l10n.commonCancel,
      onCancel: () => Navigator.pop(context),
      child: MuxSection(
        dividerIndent: 28,
        children: [
          MuxRow(
            title: l10n.themeDark,
            selected: currentMode == AppThemeMode.dark,
            trailing: check(AppThemeMode.dark),
            onTap: () => Navigator.pop(context, AppThemeMode.dark),
          ),
          MuxRow(
            title: l10n.themeLight,
            selected: currentMode == AppThemeMode.light,
            trailing: check(AppThemeMode.light),
            onTap: () => Navigator.pop(context, AppThemeMode.light),
          ),
          MuxRow(
            title: l10n.themeAmoled,
            selected: currentMode == AppThemeMode.amoled,
            trailing: check(AppThemeMode.amoled),
            onTap: () => Navigator.pop(context, AppThemeMode.amoled),
          ),
        ],
      ),
    );
  }
}
