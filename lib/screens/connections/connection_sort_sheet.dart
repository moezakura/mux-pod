import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/connection_ui_state.dart'
    show ConnectionSortOption, connectionSortProvider;
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';

/// ソート選択のボトムシートを表示する。
///
/// 元は接続一覧シェルの private メソッド（`_showSortDialog`）。
/// シェル（AppBar のソートボタン）から呼び出される。
void showSortDialog(BuildContext context, WidgetRef ref) {
  final l10n = context.l10n;
  final currentSort = ref.read(connectionSortProvider);

  showMuxSheet<void>(
    context,
    builder: (sheetContext, controller) {
      void select(ConnectionSortOption option) {
        ref.read(connectionSortProvider.notifier).setSort(option);
        controller.close();
      }

      return MuxSheet(
        title: l10n.connSortTitle,
        leadingIcon: Icons.sort,
        padding: EdgeInsets.zero,
        child: SafeArea(
          top: false,
          child: MuxSection(
            children: [
              SortOptionTile(
                title: l10n.connSortNameAsc,
                option: ConnectionSortOption.nameAsc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.nameAsc),
              ),
              SortOptionTile(
                title: l10n.connSortNameDesc,
                option: ConnectionSortOption.nameDesc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.nameDesc),
              ),
              SortOptionTile(
                title: l10n.connSortLastConnectedDesc,
                option: ConnectionSortOption.lastConnectedDesc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.lastConnectedDesc),
              ),
              SortOptionTile(
                title: l10n.connSortLastConnectedAsc,
                option: ConnectionSortOption.lastConnectedAsc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.lastConnectedAsc),
              ),
              SortOptionTile(
                title: l10n.connSortHostAsc,
                option: ConnectionSortOption.hostAsc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.hostAsc),
              ),
              SortOptionTile(
                title: l10n.connSortHostDesc,
                option: ConnectionSortOption.hostDesc,
                currentOption: currentSort,
                onTap: () => select(ConnectionSortOption.hostDesc),
              ),
            ],
          ),
        ),
      );
    },
  );
}

/// ソートオプションの選択タイル
class SortOptionTile extends StatelessWidget {
  final String title;
  final ConnectionSortOption option;
  final ConnectionSortOption currentOption;
  final VoidCallback onTap;

  const SortOptionTile({
    super.key,
    required this.title,
    required this.option,
    required this.currentOption,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final isSelected = option == currentOption;
    return MuxRow(
      title: title,
      selected: isSelected,
      trailing: isSelected
          ? Icon(Icons.check, color: tokens.accentInk, size: 20)
          : null,
      onTap: onTap,
    );
  }
}
