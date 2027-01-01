import 'package:flutter/material.dart';

import 'package:flutter_muxpod/l10n/l10n_ext.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_pane.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_session.dart';
import 'package:flutter_muxpod/services/backend/domain/multiplexer_window.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';
import 'package:flutter_muxpod/widgets/mux_press.dart';
import 'package:flutter_muxpod/widgets/mux_row.dart';
import 'package:flutter_muxpod/widgets/mux_sheet.dart';

class _TileAction {
  final IconData icon;
  final String label;
  final bool destructive;
  final VoidCallback onTap;

  const _TileAction({
    required this.icon,
    required this.label,
    required this.onTap,
    this.destructive = false,
  });
}

void _showTileActions(BuildContext context, List<_TileAction> actions) {
  showMuxSheet<void>(
    context,
    builder: (sheetContext, controller) {
      return MuxSheet(
        child: MuxSection(
          showDivider: true,
          children: [
            for (final action in actions)
              MuxRow(
                leading: Icon(action.icon, size: 20),
                title: action.label,
                destructive: action.destructive,
                onTap: () {
                  controller.close();
                  action.onTap();
                },
              ),
          ],
        ),
      );
    },
  );
}

Widget _moreButton(BuildContext context, VoidCallback onPressed) {
  final tokens = context.mux;
  return MuxPress(
    borderRadius: MuxRadii.rCtl,
    semanticLabel: MaterialLocalizations.of(context).showMenuTooltip,
    onTap: onPressed,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Center(child: Icon(Icons.more_vert, size: 20, color: tokens.t3)),
    ),
  );
}

Widget _tileRow(
  BuildContext context, {
  required bool selected,
  required Widget? leading,
  required String title,
  String? subtitle,
  Widget? trailing,
  VoidCallback? onTap,
  VoidCallback? onLongPress,
}) {
  final tokens = context.mux;
  final minHeight = subtitle != null ? MuxSizes.rowLg : MuxSizes.row;
  final titleStyle = tokens.textBody.copyWith(
    color: tokens.t1,
    fontWeight: selected ? FontWeight.bold : FontWeight.w400,
  );
  final leadingColor = selected ? tokens.accentInk : tokens.t2;

  final content = MuxPress(
    borderRadius: 0,
    semanticLabel: title,
    onTap: onTap,
    onLongPress: onLongPress,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Padding(
        padding: EdgeInsets.only(left: 28, right: trailing != null ? 8 : 24),
        child: Row(
          children: [
            if (leading != null) ...[
              IconTheme.merge(
                data: IconThemeData(color: leadingColor, size: 20),
                child: leading,
              ),
              const SizedBox(width: 14),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: titleStyle,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle,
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
  );

  Widget row = Row(
    children: [
      Expanded(child: content),
      if (trailing != null)
        Padding(padding: const EdgeInsets.only(right: 4), child: trailing),
    ],
  );
  if (selected) {
    row = ColoredBox(color: tokens.fill3, child: row);
  }
  return Semantics(container: true, selected: selected, child: row);
}

/// 共通domainセッション用Tern行
///
/// TmuxSessionTile の共通domain版。tmux session / herdr workspace を
/// [MultiplexerSession] として表示する。
class MultiplexerSessionTile extends StatelessWidget {
  final MultiplexerSession session;
  final bool isActive;
  final VoidCallback? onTap;
  final Widget? trailing;

  const MultiplexerSessionTile({
    super.key,
    required this.session,
    required this.isActive,
    this.onTap,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return _tileRow(
      context,
      selected: isActive,
      leading: const Icon(Icons.folder),
      title: session.name,
      subtitle: context.l10n.muxWindowCount(session.windowCount),
      trailing: trailing,
      onTap: onTap,
    );
  }
}

/// 共通domainウィンドウ用Tern行
///
/// TmuxWindowTile の共通domain版。tmux window / herdr tab を
/// [MultiplexerWindow] として表示する。
class MultiplexerWindowTile extends StatelessWidget {
  final MultiplexerWindow window;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onRename;
  final VoidCallback? onResize;
  final String? resizeLabel;
  final VoidCallback? onClose;

  const MultiplexerWindowTile({
    super.key,
    required this.window,
    required this.isActive,
    this.onTap,
    this.onRename,
    this.onResize,
    this.onClose,
    this.resizeLabel,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final actions = <_TileAction>[
      if (onRename != null)
        _TileAction(
          icon: Icons.drive_file_rename_outline,
          label: l10n.muxRenameWindow,
          onTap: onRename!,
        ),
      if (onResize != null)
        _TileAction(
          icon: Icons.aspect_ratio,
          label: resizeLabel ?? l10n.muxResizeWindow,
          onTap: onResize!,
        ),
      if (onClose != null)
        _TileAction(
          icon: Icons.close,
          label: l10n.muxCloseWindow,
          destructive: true,
          onTap: onClose!,
        ),
    ];

    return _tileRow(
      context,
      selected: isActive,
      leading: const Icon(Icons.tab),
      title: '${window.index}: ${window.name}',
      subtitle: l10n.muxPaneCount(window.paneCount),
      trailing: actions.isEmpty
          ? null
          : _moreButton(context, () => _showTileActions(context, actions)),
      onTap: onTap,
    );
  }
}

/// 共通domainペイン用Tern行
///
/// TmuxPaneTile の共通domain版。tmux pane / herdr pane を
/// [MultiplexerPane] として表示する。
///
/// subtitle は呼び出し側が指定する（tmux: 'WxH' / herdr: null または pane.id）。
class MultiplexerPaneTile extends StatelessWidget {
  final MultiplexerPane pane;
  final String paneTitle;
  final String? subtitle;
  final bool isActive;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final VoidCallback? onResize;
  final VoidCallback? onClose;

  const MultiplexerPaneTile({
    super.key,
    required this.pane,
    required this.paneTitle,
    this.subtitle,
    required this.isActive,
    this.onTap,
    this.onLongPress,
    this.onResize,
    this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final actions = <_TileAction>[
      if (onResize != null)
        _TileAction(
          icon: Icons.aspect_ratio,
          label: l10n.muxResizePane,
          onTap: onResize!,
        ),
      if (onClose != null)
        _TileAction(
          icon: Icons.close,
          label: l10n.muxClosePane,
          destructive: true,
          onTap: onClose!,
        ),
    ];

    final badge = Container(
      constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: isActive ? tokens.accentTint : tokens.fill2,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isActive ? tokens.accentBorder : tokens.l1),
      ),
      child: Center(
        widthFactor: 1,
        child: Text(
          '${pane.index}',
          maxLines: 1,
          style: tokens.textSub.copyWith(
            fontWeight: FontWeight.w600,
            color: isActive ? tokens.accentInk : tokens.t2,
          ),
        ),
      ),
    );

    return _tileRow(
      context,
      selected: isActive,
      leading: badge,
      title: paneTitle,
      subtitle: subtitle,
      trailing: actions.isEmpty
          ? null
          : _moreButton(context, () => _showTileActions(context, actions)),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }
}
