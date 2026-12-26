import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_row.dart';
import '../settings_category.dart';

/// カテゴリ一覧。
///
/// スマホ一覧（SettingsCategoryListView）とタブレット左ペイン
/// （SettingsMasterDetailView）で共用する。タップ先の挙動は
/// [onCategorySelected] で外部から注入する。
class SettingsCategoryList extends StatelessWidget {
  final ValueChanged<SettingsCategory> onCategorySelected;
  final SettingsCategory? selected;

  const SettingsCategoryList({
    super.key,
    required this.onCategorySelected,
    this.selected,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return MuxSection(
      children: [
        for (final category in SettingsCategory.values)
          MuxRow(
            leading: Icon(category.icon, size: 20),
            title: category.labelKey(l10n),
            selected: category == selected,
            showChevron: true,
            minHeight: MuxSizes.rowLg,
            onTap: () => onCategorySelected(category),
          ),
      ],
    );
  }
}
