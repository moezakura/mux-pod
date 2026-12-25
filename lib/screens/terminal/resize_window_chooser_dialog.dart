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
              minHeight: 50,
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: MuxButton(
              label: context.l10n.termResize,
              variant: MuxButtonVariant.primary,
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
    if (panes.isEmpty) return '?x?';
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
    int maxRight = 0;
    int maxBottom = 0;
    for (final p in panes) {
      final right = p.left + p.width;
      final bottom = p.top + p.height;
      if (right > maxRight) maxRight = right;
      if (bottom > maxBottom) maxBottom = bottom;
    }
    if (maxRight == 0) maxRight = 1;
    if (maxBottom == 0) maxBottom = 1;

    return LayoutBuilder(
      builder: (context, constraints) {
        final areaW = constraints.maxWidth - 8;
        final areaH = constraints.maxHeight - 8;

        return Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            children: [
              SizedBox(width: areaW, height: areaH),
              ...panes.map((pane) {
                final left = (pane.left / maxRight) * areaW;
                final top = (pane.top / maxBottom) * areaH;
                final width = (pane.width / maxRight) * areaW;
                final height = (pane.height / maxBottom) * areaH;

                return Positioned(
                  left: left,
                  top: top,
                  width: width.clamp(16.0, areaW),
                  height: height.clamp(10.0, areaH),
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
