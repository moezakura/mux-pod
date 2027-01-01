import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../services/tmux/tmux_models.dart';
import '../../theme/mux_tokens.dart';
import '../../l10n/l10n_ext.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';

// ====================================================================
// ResizeWindowChooserDialog
// ====================================================================

/// リサイズ対象ウィンドウをグラフィカルに選択するダイアログ
class ResizeWindowChooserDialog extends StatefulWidget {
  // inventory: LEGACY-0091
  final List<TmuxWindow> windows;
  // inventory: LEGACY-0092
  final int? activeWindowIndex;
  final void Function(TmuxWindow selectedWindow) onResize;

  const ResizeWindowChooserDialog({
    super.key,
    required this.windows,
    this.activeWindowIndex,
    required this.onResize,
  });

  @override
  State<ResizeWindowChooserDialog> createState() =>
      ResizeWindowChooserDialogState();
}

class ResizeWindowChooserDialogState extends State<ResizeWindowChooserDialog> {
  late int? _selectedWindowIndex;

  @override
  void initState() {
    super.initState();
    // デフォルト: 現在アクティブなウィンドウが選択状態
    _selectedWindowIndex = widget.activeWindowIndex;
  }

  TmuxWindow? get _selectedWindow {
    if (_selectedWindowIndex == null) return null;
    try {
      return widget.windows.firstWhere((w) => w.index == _selectedWindowIndex);
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final selected = _selectedWindow;

    return MuxSheet(
      title: context.l10n.termResizeWindow,
      foot: Row(
        children: [
          Expanded(
            child: MuxButton(
              label: context.l10n.termCancel,
              variant: MuxButtonVariant.quiet,
              expanded: true,
              minHeight: 50,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: context.l10n.termResize,
              variant: MuxButtonVariant.primary,
              expanded: true,
              minHeight: 50,
              onPressed: selected != null
                  ? () => widget.onResize(selected)
                  : null,
            ),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MuxSection(
            showDivider: true,
            children: [
              for (final window in widget.windows)
                _buildWindowCard(
                  tokens,
                  window,
                  window.index == _selectedWindowIndex,
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (selected != null)
            Text(
              context.l10n.termSelectedWindow(
                selected.name,
                _windowSizeString(selected),
              ),
              style: tokens.textMeta.copyWith(color: tokens.t2),
            )
          else
            Text(
              context.l10n.termTapWindowToSelect,
              style: tokens.textMeta.copyWith(color: tokens.t2),
            ),
        ],
      ),
    );
  }

  String _windowSizeString(TmuxWindow window) {
    final panes = window.panes;
    if (panes.isEmpty) return context.l10n.resizeSizeUnknown;
    final cols = panes
        .map((p) => p.left + p.width)
        .reduce((a, b) => a > b ? a : b);
    final rows = panes
        .map((p) => p.top + p.height)
        .reduce((a, b) => a > b ? a : b);
    return '${cols}x$rows';
  }

  Widget _buildWindowCard(
    MuxTokens tokens,
    TmuxWindow window,
    bool isSelected,
  ) {
    final panes = window.panes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MuxRow(
          key: ValueKey('terminal-resize-window-${window.index}'),
          title: '${window.name}  ${_windowSizeString(window)}',
          selected: isSelected,
          trailing: isSelected
              ? Icon(Icons.check_rounded, size: 20, color: tokens.accentInk)
              : null,
          onTap: () => setState(() => _selectedWindowIndex = window.index),
        ),
        if (panes.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(28, 2, 24, 8),
            child: SizedBox(
              height: 60,
              child: _buildPaneLayoutPreview(tokens, panes),
            ),
          ),
      ],
    );
  }

  Widget _buildPaneLayoutPreview(MuxTokens tokens, List<TmuxPane> panes) {
    var minLeft = panes.isEmpty ? 0 : panes.first.left;
    var minTop = panes.isEmpty ? 0 : panes.first.top;
    int maxRight = 0;
    int maxBottom = 0;
    for (final p in panes) {
      final right = p.left + p.width;
      final bottom = p.top + p.height;
      if (p.left < minLeft) minLeft = p.left;
      if (p.top < minTop) minTop = p.top;
      if (right > maxRight) maxRight = right;
      if (bottom > maxBottom) maxBottom = bottom;
    }
    final totalRight = math.max(1, maxRight - minLeft);
    final totalBottom = math.max(1, maxBottom - minTop);

    return LayoutBuilder(
      builder: (context, constraints) {
        final areaW = constraints.maxWidth - 8;
        final areaH = constraints.maxHeight - 8;
        if (areaW <= 0 || areaH <= 0) return const SizedBox.shrink();
        final minW = math.min(16.0, areaW);
        final minH = math.min(10.0, areaH);

        return Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              SizedBox(width: areaW, height: areaH),
              ...panes.map((pane) {
                final left = (((pane.left - minLeft) / totalRight) * areaW)
                    .clamp(0.0, math.max(0.0, areaW - minW))
                    .toDouble();
                final top = (((pane.top - minTop) / totalBottom) * areaH)
                    .clamp(0.0, math.max(0.0, areaH - minH))
                    .toDouble();
                final width = ((pane.width / totalRight) * areaW)
                    .clamp(minW, math.max(minW, areaW - left))
                    .toDouble();
                final height = ((pane.height / totalBottom) * areaH)
                    .clamp(minH, math.max(minH, areaH - top))
                    .toDouble();

                return Positioned(
                  left: left,
                  top: top,
                  width: width,
                  height: height,
                  child: Container(
                    decoration: BoxDecoration(
                      color: tokens.fill2,
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: tokens.l3, width: 1),
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
