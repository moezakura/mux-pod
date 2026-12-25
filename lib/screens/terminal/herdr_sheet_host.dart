import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/multiplexer_tiles.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import 'herdr/herdr_types.dart';
import 'pane_layout_visualizer.dart' show PaneLayoutVisualizer;
import 'selector_launch.dart' show showMultiplexerSheet;
import 'selector_sheet.dart' show SelectorContent;

/// herdr セレクタ表示のアダプタ（ui/root 領域・HerdrSheetHost 実装）。
///
/// herdr 側（HerdrSelectorPresenter 等）は [HerdrSheetContent]（汎用タイル +
/// 分割プレビュー）を組み立て、本クラスが ui の共通シート基盤
/// （`showMultiplexerSheet`）へ変換して描画する。依存方向は
/// ui → herdr_types（一方向・循環なし）。
class HerdrSheetHostImpl implements HerdrSheetHost {
  HerdrSheetHostImpl(this.contextOf);

  /// シートを開く BuildContext の供給元（root State）。
  final BuildContext Function() contextOf;

  @override
  Future<void> show({
    required String title,
    required IconData icon,
    bool topExpected = false,
    required ConcurrentSelectorLoader load,
  }) {
    final accent = contextOf().mux.accent;
    return showMultiplexerSheet(
      context: contextOf(),
      title: title,
      icon: icon,
      topExpected: topExpected,
      asyncContent: () async {
        final content = await load();
        return SelectorContent(
          headerActions: [
            for (final action in content.headerActions)
              MuxIconButton(
                tooltip: action.tooltip,
                icon: action.icon,
                color: accent,
                onPressed: action.onPressed,
              ),
          ],
          top: content.top == null ? null : _buildTop(content.top!),
          children: [for (final tile in content.tiles) _buildTile(tile)],
        );
      },
    );
  }

  Widget _buildTop(HerdrSheetTopData top) {
    return PaneLayoutVisualizer(
      panes: top.window.panes,
      activePaneId: top.activePaneId,
      onPaneSelected: top.onSelectPane,
      onSplitRequested: top.onSplitPane,
    );
  }

  Widget _buildTile(HerdrSheetTile tile) {
    // HEAD 互換: workspace / tab / pane は専用タイル（テストが型を参照）で
    // 描画する。汎用タイルは型未指定時のみ（実質 unused）。
    if (tile.session != null) {
      return MultiplexerSessionTile(
        key: tile.key,
        session: tile.session!,
        isActive: tile.isActive,
        onTap: tile.onTap,
      );
    }
    if (tile.window != null) {
      return MultiplexerWindowTile(
        key: tile.key,
        window: tile.window!,
        isActive: tile.isActive,
        onTap: tile.onTap,
        onRename: tile.onRename,
        onResize: tile.onResize,
        onClose: tile.onClose,
      );
    }
    if (tile.pane != null) {
      return MultiplexerPaneTile(
        key: tile.key,
        pane: tile.pane!,
        paneTitle: tile.title ?? '',
        subtitle: tile.subtitle,
        isActive: tile.isActive,
        onTap: tile.onTap,
        onLongPress: tile.onLongPress,
        onResize: tile.onResize,
        onClose: tile.onClose,
      );
    }
    return _buildGenericTile(tile);
  }

  Widget _buildGenericTile(HerdrSheetTile tile) {
    final context = contextOf();
    final tokens = context.mux;
    final hasActions =
        tile.onRename != null || tile.onResize != null || tile.onClose != null;

    final row = Row(
      children: [
        Expanded(
          child: MuxPress(
            borderRadius: 0,
            semanticLabel: tile.title ?? '',
            onTap: tile.onTap,
            onLongPress: tile.onLongPress,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: tile.subtitle != null
                    ? MuxSizes.rowLg
                    : MuxSizes.row,
              ),
              child: Padding(
                padding: EdgeInsets.only(left: 28, right: hasActions ? 8 : 24),
                child: Row(
                  children: [
                    if (tile.isActive) ...[
                      Icon(Icons.check, size: 20, color: tokens.accentInk),
                      const SizedBox(width: 14),
                    ],
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tile.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: tokens.textSub.copyWith(
                              color: tokens.t1,
                              fontWeight: tile.isActive
                                  ? FontWeight.bold
                                  : FontWeight.w500,
                            ),
                          ),
                          if (tile.subtitle != null)
                            Text(
                              tile.subtitle!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tokens.textMeta.copyWith(color: tokens.t3),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (hasActions)
          MuxPress(
            borderRadius: MuxRadii.rCtl,
            semanticLabel: MaterialLocalizations.of(context).showMenuTooltip,
            onTap: () => _showGenericActions(tile),
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(
                child: Icon(Icons.more_vert, size: 20, color: tokens.t3),
              ),
            ),
          ),
      ],
    );

    Widget content = tile.isActive
        ? ColoredBox(color: tokens.fill3, child: row)
        : row;
    content = Semantics(
      key: tile.key,
      container: true,
      selected: tile.isActive,
      child: content,
    );
    return content;
  }

  void _showGenericActions(HerdrSheetTile tile) {
    final context = contextOf();
    final l10n = context.l10n;
    showMuxSheet<void>(
      context,
      builder: (sheetContext, controller) {
        return MuxSheet(
          scrollable: false,
          child: MuxSection(
            showDivider: true,
            children: [
              if (tile.onRename != null)
                MuxRow(
                  leading: const Icon(
                    Icons.drive_file_rename_outline,
                    size: 20,
                  ),
                  title: l10n.muxRenameWindow,
                  onTap: () {
                    controller.close();
                    tile.onRename!.call();
                  },
                ),
              if (tile.onResize != null)
                MuxRow(
                  leading: const Icon(Icons.aspect_ratio, size: 20),
                  title: l10n.muxResizePane,
                  onTap: () {
                    controller.close();
                    tile.onResize!.call();
                  },
                ),
              if (tile.onClose != null)
                MuxRow(
                  leading: const Icon(Icons.close, size: 20),
                  title: l10n.muxClosePane,
                  destructive: true,
                  onTap: () {
                    controller.close();
                    tile.onClose!.call();
                  },
                ),
            ],
          ),
        );
      },
    );
  }
}
