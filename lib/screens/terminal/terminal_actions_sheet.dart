import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import 'widgets/ansi_terminal_model.dart' show TerminalMode;

Future<void> showTerminalActionsSheet({
  required BuildContext context,
  required String paneTitle,
  String? subtitle,
  required TerminalMode mode,
  VoidCallback? onEnterSelectMode,
  required VoidCallback onExitToNormalMode,
  VoidCallback? onInputDialog,
  VoidCallback? onPaste,
  bool canPaste = false,
  VoidCallback? onHistory,
  VoidCallback? onFileBrowser,
  bool canSendSpecialKey = false,
  void Function(String tmuxKey)? onSendSpecialKey,
  VoidCallback? onReconnect,
}) async {
  await showMuxSheet<void>(
    context,
    initialDetent: MuxSheetDetent.medium,
    builder: (sheetContext, controller) {
      final l10n = sheetContext.l10n;

      void closeThenOpen(VoidCallback? action) {
        controller.close();
        if (action != null) {
          Future<void>.delayed(const Duration(milliseconds: 200), action);
        }
      }

      void closeThenMutate(VoidCallback action) {
        controller.close();
        action();
      }

      void sendKey(String tmuxKey) {
        controller.close();
        onSendSpecialKey?.call(tmuxKey);
      }

      final quickTiles = <Widget>[
        if (mode != TerminalMode.select && onEnterSelectMode != null)
          _ActionTile(
            icon: Icons.unfold_more,
            label: l10n.termSelectMode,
            onTap: () => closeThenMutate(onEnterSelectMode),
          ),
        if (mode == TerminalMode.select)
          _ActionTile(
            icon: Icons.keyboard,
            label: l10n.termNormalMode,
            onTap: () => closeThenMutate(onExitToNormalMode),
          ),
        if (onInputDialog != null)
          _ActionTile(
            icon: Icons.keyboard_alt_outlined,
            label: l10n.termInput,
            onTap: () => closeThenOpen(onInputDialog),
          ),
        if (canPaste && onPaste != null)
          _ActionTile(
            icon: Icons.content_paste,
            label: l10n.termPaste,
            onTap: () => closeThenOpen(onPaste),
          ),
        if (onFileBrowser != null)
          _ActionTile(
            icon: Icons.folder_outlined,
            label: l10n.termFileBrowser,
            onTap: () => closeThenOpen(onFileBrowser),
          ),
      ];

      final actionRows = <Widget>[
        if (onHistory != null)
          MuxRow(
            leading: const Icon(Icons.history),
            title: l10n.termCommandHistory,
            onTap: () => closeThenOpen(onHistory),
          ),
        if (onReconnect != null)
          MuxRow(
            leading: const Icon(Icons.refresh),
            title: l10n.termReconnectNow,
            onTap: () => closeThenOpen(onReconnect),
          ),
      ];

      return MuxSheet(
        title: paneTitle,
        subtitle: subtitle,
        leadingIcon: Icons.terminal,
        doneLabel: l10n.termDone,
        onDone: () => controller.close(),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (quickTiles.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _QuickTiles(tiles: quickTiles),
              ),
            if (canSendSpecialKey &&
                onSendSpecialKey != null &&
                mode != TerminalMode.scrollSend)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: _SpecialKeyButtons(onKey: sendKey, labelFor: _keyLabel),
              ),
            if (actionRows.isNotEmpty) MuxSection(children: actionRows),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

String _keyLabel(String tmuxKey) {
  return switch (tmuxKey) {
    'Home' => 'Home',
    'End' => 'End',
    'PPage' => 'PgUp',
    'NPage' => 'PgDn',
    _ => tmuxKey,
  };
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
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

class _QuickTiles extends StatelessWidget {
  const _QuickTiles({required this.tiles});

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

class _SpecialKeyButtons extends StatelessWidget {
  const _SpecialKeyButtons({required this.onKey, required this.labelFor});

  final void Function(String tmuxKey) onKey;
  final String Function(String tmuxKey) labelFor;

  @override
  Widget build(BuildContext context) {
    const keys = ['Home', 'End', 'PPage', 'NPage'];
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(15) / 15;
        final wrap = constraints.maxWidth < 300 || scale > 1.3;
        if (!wrap) {
          return Row(
            children: [
              for (final key in keys)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: MuxButton(
                      label: labelFor(key),
                      variant: MuxButtonVariant.default_,
                      expanded: true,
                      minHeight: 44,
                      onPressed: () => onKey(key),
                    ),
                  ),
                ),
            ],
          );
        }
        const gap = 8.0;
        final itemWidth = math.max(0.0, (constraints.maxWidth - gap) / 2);
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final key in keys)
              SizedBox(
                width: itemWidth,
                child: MuxButton(
                  label: labelFor(key),
                  variant: MuxButtonVariant.default_,
                  expanded: true,
                  minHeight: 44,
                  onPressed: () => onKey(key),
                ),
              ),
          ],
        );
      },
    );
  }
}
