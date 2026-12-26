import 'dart:math' as math;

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
    final highlightDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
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

    if (maxRight <= minLeft || maxBottom <= minTop) {
      return const SizedBox.shrink();
    }

    // 0 起点へ正規化した全体サイズ
    maxRight -= minLeft;
    maxBottom -= minTop;

    // アスペクト比を計算
    final aspectRatio = (maxRight / maxBottom).clamp(0.5, 3.0);
    final media = MediaQuery.of(context);
    final availableHeight = math.max(
      0.0,
      media.size.height - media.viewInsets.bottom,
    );
    final maxPreviewHeight = math.min(
      180.0,
      math.max(72.0, availableHeight * 0.22),
    );

    return Padding(
      padding: const EdgeInsets.all(16),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth;
          if (maxWidth <= 0 || maxPreviewHeight <= 0) {
            return const SizedBox.shrink();
          }
          var previewHeight = maxWidth / aspectRatio;
          var previewWidth = maxWidth;
          if (previewHeight > maxPreviewHeight) {
            previewHeight = maxPreviewHeight;
            previewWidth = previewHeight * aspectRatio;
          }

          return Center(
            child: SizedBox(
              width: previewWidth,
              height: previewHeight,
              child: LayoutBuilder(
                builder: (context, preview) {
                  final containerWidth = preview.maxWidth;
                  final containerHeight = preview.maxHeight;
                  if (containerWidth <= 0 || containerHeight <= 0) {
                    return const SizedBox.shrink();
                  }

                  // スケール係数を計算
                  final scaleX = containerWidth / maxRight;
                  final scaleY = containerHeight / maxBottom;
                  const gap = 2.0;
                  final canSplitInline = widget.onSplitRequested != null;
                  final inlineSplitMinHeight = _inlineSplitMinHeight(context);

                  return Stack(
                    children: widget.panes.map((pane) {
                      final isActive = pane.id == widget.activePaneId;

                      // 実際の位置とサイズからRectを計算（0 起点へ正規化済み）
                      final left = ((pane.left - minLeft) * scaleX)
                          .clamp(0.0, math.max(0.0, containerWidth - gap))
                          .toDouble();
                      final top = ((pane.top - minTop) * scaleY)
                          .clamp(0.0, math.max(0.0, containerHeight - gap))
                          .toDouble();
                      final width = math.max(
                        gap,
                        math.min(
                          pane.width * scaleX - gap,
                          containerWidth - left,
                        ),
                      );
                      final height = math.max(
                        gap,
                        math.min(
                          pane.height * scaleY - gap,
                          containerHeight - top,
                        ),
                      );
                      final isSplitMode =
                          canSplitInline &&
                          _splitModeActivePaneId == pane.id &&
                          width >= _minInlineWidth &&
                          height >= inlineSplitMinHeight;

                      return Positioned(
                        left: left,
                        top: top,
                        width: width,
                        height: height,
                        child: Semantics(
                          button: true,
                          selected: isActive,
                          label: context.l10n.termPaneLabel(pane.index),
                          onTap: () =>
                              _handlePaneTap(pane, isActive, width, height),
                          child: ExcludeSemantics(
                            child: GestureDetector(
                              key: ValueKey('terminal-pane-layout-${pane.id}'),
                              onTap: () =>
                                  _handlePaneTap(pane, isActive, width, height),
                              child: AnimatedContainer(
                                duration: highlightDuration,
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
                          ),
                        ),
                      );
                    }).toList(),
                  );
                },
              ),
            ),
          );
        },
      ),
    );
  }

  static const _minInlineWidth = 104.0;
  static const _minInlineHeight = 80.0;

  double _inlineSplitMinHeight(BuildContext context) {
    final tokens = context.mux;
    final titleHeight =
        MediaQuery.textScalerOf(context).scale(tokens.textTitle.fontSize!) *
        (tokens.textTitle.height ?? 1.4);
    return math.max(_minInlineHeight, titleHeight + 52);
  }

  bool _canUseInlineSplit(double width, double height) {
    return widget.onSplitRequested != null &&
        width >= _minInlineWidth &&
        height >= _inlineSplitMinHeight(context);
  }

  void _handlePaneTap(
    MultiplexerPane pane,
    bool isActive,
    double width,
    double height,
  ) {
    if (isActive && widget.onSplitRequested != null) {
      if (!_canUseInlineSplit(width, height)) {
        if (_splitModeActivePaneId != null) {
          setState(() => _splitModeActivePaneId = null);
        }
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
      fontWeight: FontWeight.w600,
      color: isActive ? tokens.accentInk : tokens.t2,
    );

    if (isActive && isSplitMode) {
      // 分割モード: アイコンボタン表示
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text('${pane.index}', style: indexStyle),
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildSplitButton(
                key: ValueKey('terminal-split-right-${pane.id}'),
                painter: SplitRightIconPainter(color: tokens.accent),
                semanticLabel: context.l10n.termSplitRight,
                onTap: () => widget.onSplitRequested!(
                  pane.id,
                  SplitDirection.horizontal,
                ),
              ),
              const SizedBox(width: 8),
              _buildSplitButton(
                key: ValueKey('terminal-split-down-${pane.id}'),
                painter: SplitDownIconPainter(color: tokens.accent),
                semanticLabel: context.l10n.termSplitDown,
                onTap: () =>
                    widget.onSplitRequested!(pane.id, SplitDirection.vertical),
              ),
            ],
          ),
        ],
      );
    }

    // 通常表示
    final content = Column(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${pane.index}', style: indexStyle),
        if (isActive &&
            widget.onSplitRequested != null &&
            width > 60 &&
            height > 40) ...[
          const SizedBox(height: 2),
          Text(
            context.l10n.termTapToSplit,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textCap.copyWith(color: tokens.accentInk),
          ),
        ] else if (width > 80 && height > 50) ...[
          const SizedBox(height: 2),
          Text(
            '${pane.width}x${pane.height}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textCap.copyWith(color: tokens.t3),
          ),
        ],
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(2),
      child: FittedBox(fit: BoxFit.scaleDown, child: content),
    );
  }

  Widget _buildSplitButton({
    Key? key,
    required CustomPainter painter,
    required VoidCallback onTap,
    required String semanticLabel,
  }) {
    final tokens = context.mux;
    return MuxPress(
      key: key,
      borderRadius: MuxRadii.rCtl,
      onTap: onTap,
      semanticLabel: semanticLabel,
      child: Container(
        width: MuxSizes.ctlH,
        height: MuxSizes.ctlH,
        decoration: BoxDecoration(
          color: tokens.accentTint,
          borderRadius: BorderRadius.circular(MuxRadii.rCtl),
          border: Border.all(color: tokens.accentBorder),
        ),
        child: Center(
          child: CustomPaint(size: const Size(20, 20), painter: painter),
        ),
      ),
    );
  }
}
