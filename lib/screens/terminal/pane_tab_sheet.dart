import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import 'widgets/ansi_terminal_model.dart' show TerminalMode;

Future<void> showPaneTabSheet({
  required BuildContext context,
  required TerminalMode mode,
  required bool isZoomed,
  required double effectiveZoom,
  required VoidCallback onExitToNormalMode,
  required VoidCallback onEnterScrollSendMode,
  required VoidCallback onEnterSelectMode,
  required VoidCallback onResetZoom,
  required VoidCallback onOpenSettings,
  required VoidCallback onDisconnect,
  required VoidCallback onSheetClosed,
  String? title,
  String? subtitle,
  String? paneSectionTitle,
  String? windowSectionTitle,
  VoidCallback? onFileBrowser,
  VoidCallback? onNewWindow,
  VoidCallback? onSwitchPane,
  VoidCallback? onSwitchWindow,
  VoidCallback? onSwitchSession,
  VoidCallback? onResizePane,
  VoidCallback? onResizeWindow,
  VoidCallback? onRenameWindow,
  VoidCallback? onClosePane,
  VoidCallback? onCloseWindow,
  VoidCallback? onSplitRight,
  VoidCallback? onSplitDown,
  VoidCallback? onInputDialog,
  VoidCallback? onPaste,
  bool canPaste = false,
  VoidCallback? onReconnect,
  bool Function()? isSafe,
}) async {
  try {
    await showMuxSheet<void>(
      context,
      initialDetent: MuxSheetDetent.medium,
      builder: (sheetContext, controller) {
        final l10n = sheetContext.l10n;
        final tokens = sheetContext.mux;
        final safe = isSafe ?? () => true;

        void closeThenOpen(VoidCallback? action) {
          controller.close();
          if (action == null) return;
          Future<void>.delayed(const Duration(milliseconds: 200), () {
            if (safe()) action();
          });
        }

        void closeThenMutate(VoidCallback action) {
          controller.close();
          action();
        }

        final quickTiles = <Widget>[
          if (onFileBrowser != null)
            _SheetActionTile(
              icon: Icons.folder_outlined,
              label: l10n.termFileBrowser,
              onTap: () => closeThenOpen(onFileBrowser),
            ),
          if (onNewWindow != null)
            _SheetActionTile(
              icon: Icons.add,
              label: l10n.termNewWindow,
              onTap: () => closeThenOpen(onNewWindow),
            ),
          if (onInputDialog != null)
            _SheetActionTile(
              icon: Icons.keyboard_alt_outlined,
              label: l10n.termInput,
              onTap: () => closeThenOpen(onInputDialog),
            ),
          if (canPaste && onPaste != null)
            _SheetActionTile(
              icon: Icons.content_paste,
              label: l10n.termPaste,
              onTap: () => closeThenOpen(onPaste),
            ),
        ];

        final paneRows = <Widget>[
          if (onSwitchPane != null)
            MuxRow(
              leading: const Icon(Icons.select_all_outlined),
              title: l10n.termSelectPane,
              showChevron: true,
              onTap: () => closeThenOpen(onSwitchPane),
            ),
          if (onSplitRight != null)
            MuxRow(
              leading: const Icon(Icons.view_column_outlined),
              title: l10n.termSplitRight,
              onTap: () => closeThenMutate(onSplitRight),
            ),
          if (onSplitDown != null)
            MuxRow(
              leading: const Icon(Icons.view_agenda_outlined),
              title: l10n.termSplitDown,
              onTap: () => closeThenMutate(onSplitDown),
            ),
          if (onResizePane != null)
            MuxRow(
              leading: const Icon(Icons.open_in_full),
              title: l10n.termResizePane,
              onTap: () => closeThenOpen(onResizePane),
            ),
          if (onClosePane != null)
            MuxRow(
              leading: const Icon(Icons.close),
              title: l10n.muxClosePane,
              destructive: true,
              onTap: () => closeThenOpen(onClosePane),
            ),
        ];

        final windowRows = <Widget>[
          if (onSwitchWindow != null)
            MuxRow(
              leading: const Icon(Icons.select_all_outlined),
              title: l10n.termSelectWindow,
              showChevron: true,
              onTap: () => closeThenOpen(onSwitchWindow),
            ),
          if (onSwitchSession != null)
            MuxRow(
              leading: const Icon(Icons.folder_outlined),
              title: l10n.termSelectSession,
              showChevron: true,
              onTap: () => closeThenOpen(onSwitchSession),
            ),
          if (onResizeWindow != null)
            MuxRow(
              leading: const Icon(Icons.open_in_full),
              title: l10n.termResizeWindow,
              onTap: () => closeThenOpen(onResizeWindow),
            ),
          if (onRenameWindow != null)
            MuxRow(
              leading: const Icon(Icons.drive_file_rename_outline),
              title: l10n.muxRenameWindow,
              onTap: () => closeThenOpen(onRenameWindow),
            ),
          if (onCloseWindow != null)
            MuxRow(
              leading: const Icon(Icons.close),
              title: l10n.muxCloseWindow,
              destructive: true,
              onTap: () => closeThenOpen(onCloseWindow),
            ),
        ];

        final optionRows = <Widget>[
          MuxRow(
            leading: const Icon(Icons.keyboard),
            title: l10n.termNormalMode,
            subtitle: l10n.termNormalModeSubtitle,
            selected: mode == TerminalMode.normal,
            trailing: mode == TerminalMode.normal
                ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                : null,
            onTap: () => closeThenMutate(onExitToNormalMode),
          ),
          MuxRow(
            leading: const Icon(Icons.swipe_up),
            title: l10n.termScrollSendMode,
            subtitle: l10n.termScrollSendModeSubtitle,
            selected: mode == TerminalMode.scrollSend,
            trailing: mode == TerminalMode.scrollSend
                ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                : null,
            onTap: () => closeThenMutate(onEnterScrollSendMode),
          ),
          MuxRow(
            leading: const Icon(Icons.unfold_more),
            title: l10n.termSelectMode,
            subtitle: l10n.termSelectModeSubtitle,
            selected: mode == TerminalMode.select,
            trailing: mode == TerminalMode.select
                ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                : null,
            onTap: () => closeThenMutate(onEnterSelectMode),
          ),
          MuxRow(
            leading: const Icon(Icons.zoom_out_map),
            title: l10n.termResetZoom,
            subtitle: isZoomed
                ? l10n.termCurrentZoom((effectiveZoom * 100).round())
                : l10n.termPinchToZoom,
            enabled: isZoomed,
            onTap: isZoomed ? () => closeThenMutate(onResetZoom) : null,
          ),
          MuxRow(
            leading: const Icon(Icons.settings_outlined),
            title: l10n.termSettings,
            subtitle: l10n.termSettingsSubtitle,
            onTap: () => closeThenOpen(onOpenSettings),
          ),
          if (onReconnect != null)
            MuxRow(
              leading: const Icon(Icons.refresh),
              title: l10n.termReconnectNow,
              onTap: () => closeThenOpen(onReconnect),
            ),
          MuxRow(
            leading: const Icon(Icons.power_settings_new),
            title: l10n.termDisconnect,
            subtitle: l10n.termCloseSshConnection,
            destructive: true,
            onTap: () => closeThenOpen(onDisconnect),
          ),
        ];

        return MuxSheet(
          title: title ?? l10n.termTerminalOptions,
          subtitle: subtitle,
          leadingIcon: Icons.tune_rounded,
          doneLabel: l10n.termDone,
          onDone: () => controller.close(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (quickTiles.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: _SheetQuickTiles(tiles: quickTiles),
                ),
              if (paneSectionTitle != null && paneRows.isNotEmpty)
                MuxSection(title: paneSectionTitle, children: paneRows),
              if (windowSectionTitle != null && windowRows.isNotEmpty)
                MuxSection(title: windowSectionTitle, children: windowRows),
              MuxSection(title: l10n.termTerminalOptions, children: optionRows),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  } finally {
    onSheetClosed();
  }
}

class _SheetActionTile extends StatelessWidget {
  const _SheetActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return MuxPress(
      borderRadius: MuxRadii.rCtl,
      onTap: onTap,
      semanticLabel: label,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 76),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 20, color: tokens.t2),
              const SizedBox(height: MuxSpacing.gapSm),
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: tokens.textMeta.copyWith(
                  color: tokens.t1,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetQuickTiles extends StatelessWidget {
  const _SheetQuickTiles({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final wrap = constraints.maxWidth < 300 || scale > 1.3;
        if (!wrap || tiles.length == 1) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < tiles.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: tiles[i]),
              ],
            ],
          );
        }
        const gap = 8.0;
        final itemWidth = math.max(0.0, (constraints.maxWidth - gap) / 2);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final tile in tiles) SizedBox(width: itemWidth, child: tile),
          ],
        );
      },
    );
  }
}
