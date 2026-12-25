import 'package:flutter/material.dart';

import '../../services/backend/domain/multiplexer_pane.dart';
import '../../services/tmux/commands/layout.dart';
import '../../theme/mux_tokens.dart';
import '../../l10n/l10n_ext.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import 'pane_layout_painter.dart';

/// ペインレイアウトをインタラクティブに表示するウィジェット
///
/// 各ペインをタップで選択可能。ペイン番号も表示。
class PaneLayoutVisualizer extends StatefulWidget {
  final List<MultiplexerPane> panes;
  final String? activePaneId;
  // inventory: LEGACY-0084
  final void Function(String paneId) onPaneSelected;
  final void Function(String paneId, SplitDirection direction)?
  onSplitRequested;

  const PaneLayoutVisualizer({
    super.key,
    required this.panes,
    this.activePaneId,
    required this.onPaneSelected,
    this.onSplitRequested,
  });

  @override
  State<PaneLayoutVisualizer> createState() => PaneLayoutVisualizerState();
}

class PaneLayoutVisualizerState extends State<PaneLayoutVisualizer> {
  /// 分割モードが有効なペインID（nullなら通常表示）
  String? _splitModeActivePaneId;

  @override
  Widget build(BuildContext context) {
    if (widget.panes.isEmpty) return const SizedBox.shrink();

    final tokens = context.mux;
    // ウィンドウ全体のサイズを計算（全ペインを含む範囲）。herdr の layout rect
    // は 0 起点でないため（実測 x:26 / y:1）、min を 0 起点へ正規化する
    // （tmux は 0 起点パースのため正規化は恒等）。
    int minLeft = widget.panes.first.left;
    int minTop = widget.panes.first.top;
    int maxRight = 0;
    int maxBottom = 0;
    for (final pane in widget.panes) {
      final right = pane.left + pane.width;
      final bottom = pane.top + pane.height;
      if (pane.left < minLeft) minLeft = pane.left;
      if (pane.top < minTop) minTop = pane.top;
      if (right > maxRight) maxRight = right;
      if (bottom > maxBottom) maxBottom = bottom;
    }

    if (maxRight == 0 || maxBottom == 0) return const SizedBox.shrink();

    // 0 起点へ正規化した全体サイズ
    maxRight -= minLeft;
    maxBottom -= minTop;

    // アスペクト比を計算
    final aspectRatio = maxRight / maxBottom;

    return Container(
      padding: const EdgeInsets.all(16),
      child: AspectRatio(
        aspectRatio: aspectRatio.clamp(0.5, 3.0),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final containerWidth = constraints.maxWidth;
            final containerHeight = constraints.maxHeight;

            // スケール係数を計算
            final scaleX = containerWidth / maxRight;
            final scaleY = containerHeight / maxBottom;
            const gap = 2.0;

            return Stack(
              children: widget.panes.map((pane) {
                final isActive = pane.id == widget.activePaneId;
                final isSplitMode = _splitModeActivePaneId == pane.id;

                // 実際の位置とサイズからRectを計算（0 起点へ正規化済み）
                final left = (pane.left - minLeft) * scaleX;
                final top = (pane.top - minTop) * scaleY;
                final width = pane.width * scaleX - gap;
                final height = pane.height * scaleY - gap;

                return Positioned(
                  left: left,
                  top: top,
                  width: width,
                  height: height,
                  child: GestureDetector(
                    key: ValueKey('terminal-pane-layout-${pane.id}'),
                    onTap: () => _handlePaneTap(pane, isActive, width, height),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      decoration: BoxDecoration(
                        color: isActive
                            ? tokens.accent.withValues(alpha: 0.3)
                            : tokens.l2,
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(
                          color: isActive ? tokens.accent : tokens.l4,
                          width: isActive ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: _buildPaneContent(
                          pane: pane,
                          isActive: isActive,
                          isSplitMode: isSplitMode,
                          width: width,
                          height: height,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            );
          },
        ),
      ),
    );
  }

  /// インライン分割アイコンが収まる最小サイズ
  static const _minInlineWidth = 80.0;
  static const _minInlineHeight = 60.0;

  void _handlePaneTap(
    MultiplexerPane pane,
    bool isActive,
    double width,
    double height,
  ) {
    if (isActive && widget.onSplitRequested != null) {
      if (width < _minInlineWidth || height < _minInlineHeight) {
        // 小さいペイン → モーダルダイアログで分割方向を選択
        _showSplitDialog(pane);
      } else {
        // 大きいペイン → インラインで分割モード切り替え
        setState(() {
          _splitModeActivePaneId = _splitModeActivePaneId == pane.id
              ? null
              : pane.id;
        });
      }
    } else {
      // 非アクティブペインをタップ → ペイン選択
      widget.onPaneSelected(pane.id);
    }
  }

  void _showSplitDialog(MultiplexerPane pane) {
    showMuxSheet<void>(
      context,
      builder: (sheetContext, controller) {
        final tokens = sheetContext.mux;
        return MuxSheet(
          title: sheetContext.l10n.termSplitPaneTitle(pane.index),
          scrollable: false,
          child: MuxSection(
            showDivider: true,
            children: [
              MuxRow(
                leading: CustomPaint(
                  size: const Size(24, 24),
                  painter: SplitRightIconPainter(color: tokens.accent),
                ),
                title: sheetContext.l10n.termSplitRight,
                onTap: () {
                  controller.close();
                  widget.onSplitRequested!(pane.id, SplitDirection.horizontal);
                },
              ),
              MuxRow(
                leading: CustomPaint(
                  size: const Size(24, 24),
                  painter: SplitDownIconPainter(color: tokens.accent),
                ),
                title: sheetContext.l10n.termSplitDown,
                onTap: () {
                  controller.close();
                  widget.onSplitRequested!(pane.id, SplitDirection.vertical);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPaneContent({
    required MultiplexerPane pane,
    required bool isActive,
    required bool isSplitMode,
    required double width,
    required double height,
  }) {
    final tokens = context.mux;
    final indexStyle = tokens.textTitle.copyWith(
      fontSize: width > 60 ? 18 : 14,
      fontWeight: FontWeight.w700,
      color: isActive ? tokens.accentInk : tokens.t1.withValues(alpha: 0.75),
    );

    if (isActive && isSplitMode) {
      // 分割モード: アイコンボタン表示
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text('${pane.index}', style: indexStyle),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildSplitButton(
                key: ValueKey('terminal-split-right-${pane.id}'),
                painter: SplitRightIconPainter(color: tokens.accent),
                onTap: () => widget.onSplitRequested!(
                  pane.id,
                  SplitDirection.horizontal,
                ),
              ),
              const SizedBox(width: 8),
              _buildSplitButton(
                key: ValueKey('terminal-split-down-${pane.id}'),
                painter: SplitDownIconPainter(color: tokens.accent),
                onTap: () =>
                    widget.onSplitRequested!(pane.id, SplitDirection.vertical),
              ),
            ],
          ),
        ],
      );
    }

    // 通常表示
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('${pane.index}', style: indexStyle),
        if (isActive &&
            widget.onSplitRequested != null &&
            width > 60 &&
            height > 40) ...[
          const SizedBox(height: 2),
          Text(
            context.l10n.termTapToSplit,
            style: tokens.textCap.copyWith(
              fontSize: 8,
              color: tokens.accentInk.withValues(alpha: 0.7),
            ),
          ),
        ] else if (width > 80 && height > 50) ...[
          const SizedBox(height: 2),
          Text(
            '${pane.width}x${pane.height}',
            style: tokens.textCap.copyWith(
              fontSize: 9,
              color: tokens.t1.withValues(alpha: 0.5),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSplitButton({
    Key? key,
    required CustomPainter painter,
    required VoidCallback onTap,
  }) {
    final tokens = context.mux;
    return MuxPress(
      key: key,
      borderRadius: MuxRadii.rChip,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: tokens.accentTint,
          borderRadius: BorderRadius.circular(MuxRadii.rChip),
          border: Border.all(color: tokens.accentBorder),
        ),
        child: CustomPaint(size: const Size(20, 20), painter: painter),
      ),
    );
  }
}
