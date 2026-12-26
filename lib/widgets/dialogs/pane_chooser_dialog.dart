import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../services/backend/domain/multiplexer_pane.dart';
import '../../theme/mux_tokens.dart';
import '../mux_button.dart';
import '../mux_row.dart';
import '../mux_sheet.dart';

// ====================================================================
// PaneChooserDialog（tmux / herdr 共通の対象 pane 選択モーダル）
// ====================================================================

/// リサイズ対象 pane をグラフィカルに選択する共通ダイアログ。
///
/// [MultiplexerPane] ベースのため tmux / herdr の両バックエンドで共用できる
/// （選択肢A: 二重実装による描画ズレ・振る舞い乖離の排除・R6）。
/// 旧 `_ResizePaneChooserDialog`（TmuxPane 依存）と旧 `_PaneLayoutVisualizer`
/// の 0 起点正規化（min 引き算方式）を一般化した実装。
///
/// - 0 起点正規化: herdr の rect は 0 起点でない（実測 x:26 / y:1）ため、
///   全 pane の minLeft / minTop を引いて描画する。
/// - 初期選択: [initialPaneId] → リスト内 active（`pane.active`）→ `panes.first`
///   （条件10 フォールバックチェーン）。どれも該当しなければ未選択。
/// - ラベル: [labelBuilder] が非 null ならその結果（herdr の cwd 表示等）、
///   null なら `'Pane N'`（index ベース・条件9）。
/// - 'Selected: Pane N (WxH)' 形式（tmux 互換文言・H-6）。
/// - 未選択時・空リスト時は Resize ボタン disabled（tmux L7501 の前例）。
/// - [onResize] は選択済みのときのみ発火する。失敗時 throw せず return・
///   sync・副作用は呼び出し元コールバック起動のみ。
class PaneChooserDialog extends StatefulWidget {
  /// 選択候補の pane 一覧（空可: グリッド非表示・Resize disabled）。
  final List<MultiplexerPane> panes;

  /// 初期選択 pane の id（null 可・不在時はフォールバックチェーンを適用）。
  final String? initialPaneId;

  /// pane の表示ラベルを生成するビルダー（null なら `'Pane N'`）。
  /// 戻り値 null / 空文字は `'Pane N'` へフォールバックする。
  final String? Function(MultiplexerPane pane)? labelBuilder;

  /// 選択済み pane の id で呼ばれるコールバック（Resize ボタン押下時のみ）。
  final void Function(String paneId) onResize;

  const PaneChooserDialog({
    super.key,
    required this.panes,
    this.initialPaneId,
    this.labelBuilder,
    required this.onResize,
  });

  @override
  State<PaneChooserDialog> createState() => _PaneChooserDialogState();
}

class _PaneChooserDialogState extends State<PaneChooserDialog> {
  String? _selectedPaneId;

  @override
  void initState() {
    super.initState();
    _selectedPaneId = _resolveInitialSelection();
  }

  /// 初期選択フォールバックチェーン（条件10）:
  /// [initialPaneId]（リスト内に存在する場合）→ リスト内 active → panes.first。
  String? _resolveInitialSelection() {
    if (widget.panes.isEmpty) return null;

    final initial = widget.initialPaneId;
    if (initial != null) {
      for (final pane in widget.panes) {
        if (pane.id == initial) return pane.id;
      }
    }
    for (final pane in widget.panes) {
      if (pane.active) return pane.id;
    }
    return widget.panes.first.id;
  }

  MultiplexerPane? get _selectedPane {
    final id = _selectedPaneId;
    if (id == null) return null;
    for (final pane in widget.panes) {
      if (pane.id == id) return pane;
    }
    return null;
  }

  /// ラベル生成（条件9）: labelBuilder の結果 or `'Pane N'`（index ベース）。
  String _labelFor(MultiplexerPane pane) {
    final custom = widget.labelBuilder?.call(pane);
    if (custom != null && custom.isNotEmpty) return custom;
    return context.l10n.termPaneLabel(pane.index);
  }

  /// サイズ表記（width/height <= 0 のサイズ不明 pane は「サイズ不明」・E1）。
  String _sizeLabel(MultiplexerPane pane) {
    if (pane.width <= 0 || pane.height <= 0) {
      return context.l10n.paneChooserSizeUnknown;
    }
    return '${pane.width}x${pane.height}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final selected = _selectedPane;

    return MuxSheet(
      title: context.l10n.paneChooserTitle,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: context.l10n.paneChooserCancel,
              variant: MuxButtonVariant.quiet,
              expanded: true,
              minHeight: 50,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: context.l10n.paneChooserResize,
              variant: MuxButtonVariant.primary,
              expanded: true,
              minHeight: 50,
              // 未選択・空リスト時は disabled（tmux L7501 の前例）
              onPressed: selected != null
                  ? () => widget.onResize(selected.id)
                  : null,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ペインレイアウトのグリッドプレビュー（空リストは非表示）
          _buildSelectablePaneGrid(),
          const SizedBox(height: 12),
          // 選択中のペイン情報
          if (selected != null)
            Text(
              context.l10n.paneChooserSelected(
                _labelFor(selected),
                _sizeLabel(selected),
              ),
              style: tokens.textMeta,
            )
          else if (widget.panes.isNotEmpty)
            Text(context.l10n.paneChooserTapToSelect, style: tokens.textMeta),
          if (widget.panes.isNotEmpty) ...[
            const SizedBox(height: 8),
            MuxSection(
              showDivider: true,
              children: [
                for (final pane in widget.panes)
                  MuxRow(
                    key: ValueKey('terminal-resize-pane-row-${pane.id}'),
                    title: _labelFor(pane),
                    subtitle: _sizeLabel(pane),
                    selected: pane.id == _selectedPaneId,
                    trailing: pane.id == _selectedPaneId
                        ? Icon(
                            Icons.check_rounded,
                            size: 20,
                            color: tokens.accentInk,
                          )
                        : null,
                    onTap: () => setState(() => _selectedPaneId = pane.id),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectablePaneGrid() {
    if (widget.panes.isEmpty) return const SizedBox.shrink();
    final tokens = context.mux;
    final selectionDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 150);

    // 0 起点へ正規化（全 pane の min を引く・L6527-6547 と同方式）。
    // herdr の layout rect は 0 起点でないため（実測 x:26 / y:1）、min を
    // 引いて描画する（tmux は 0 起点のため正規化は恒等）。
    var minLeft = widget.panes.first.left;
    var minTop = widget.panes.first.top;
    var maxRight = 0;
    var maxBottom = 0;
    for (final pane in widget.panes) {
      final right = pane.left + pane.width;
      final bottom = pane.top + pane.height;
      if (pane.left < minLeft) minLeft = pane.left;
      if (pane.top < minTop) minTop = pane.top;
      if (right > maxRight) maxRight = right;
      if (bottom > maxBottom) maxBottom = bottom;
    }

    maxRight -= minLeft;
    maxBottom -= minTop;
    if (maxRight == 0) maxRight = 1;
    if (maxBottom == 0) maxBottom = 1;

    final media = MediaQuery.of(context);
    final availableHeight = math.max(
      0.0,
      media.size.height - media.viewInsets.bottom,
    );

    return Container(
      height: (availableHeight * 0.18).clamp(72.0, 150.0),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: tokens.bg2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: tokens.l2),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const pad = 4.0;
          final areaW = constraints.maxWidth - pad * 2;
          final areaH = constraints.maxHeight - pad * 2;
          if (areaW <= 0 || areaH <= 0) return const SizedBox.shrink();

          final scaleX = areaW / maxRight;
          final scaleY = areaH / maxBottom;
          final minCellW = math.min(20.0, areaW);
          final minCellH = math.min(14.0, areaH);

          return Padding(
            padding: const EdgeInsets.all(pad),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                SizedBox(width: areaW, height: areaH),
                ...widget.panes.map((pane) {
                  final isSelected = pane.id == _selectedPaneId;
                  // 正規化済みの位置とサイズから Rect を計算
                  final left = ((pane.left - minLeft) * scaleX)
                      .clamp(0.0, math.max(0.0, areaW - minCellW))
                      .toDouble();
                  final top = ((pane.top - minTop) * scaleY)
                      .clamp(0.0, math.max(0.0, areaH - minCellH))
                      .toDouble();
                  final width = (pane.width * scaleX)
                      .clamp(minCellW, math.max(minCellW, areaW - left))
                      .toDouble();
                  final height = (pane.height * scaleY)
                      .clamp(minCellH, math.max(minCellH, areaH - top))
                      .toDouble();
                  final label = '${_labelFor(pane)}, ${_sizeLabel(pane)}';

                  return Positioned(
                    left: left,
                    top: top,
                    width: width,
                    height: height,
                    child: Semantics(
                      button: true,
                      selected: isSelected,
                      label: label,
                      onTap: () => setState(() => _selectedPaneId = pane.id),
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          key: ValueKey('terminal-resize-pane-${pane.id}'),
                          onTap: () =>
                              setState(() => _selectedPaneId = pane.id),
                          child: AnimatedContainer(
                            duration: selectionDuration,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? tokens.accentTint
                                  : tokens.bg4,
                              borderRadius: BorderRadius.circular(4),
                              border: Border.all(
                                color: isSelected ? tokens.accent : tokens.l2,
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 2,
                                ),
                                child: Text(
                                  '${pane.index}\n${_sizeLabel(pane)}',
                                  textAlign: TextAlign.center,
                                  style: tokens.textCap.copyWith(
                                    color: isSelected
                                        ? tokens.accentInk
                                        : tokens.t2,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          );
        },
      ),
    );
  }
}
