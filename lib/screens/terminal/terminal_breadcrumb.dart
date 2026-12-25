import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_ext.dart';
import '../../providers/ssh_provider.dart';
import '../../providers/tmux_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_press.dart';
import '../../widgets/mux_top_bar.dart';
import 'terminal_overlays.dart';
import 'widgets/ansi_terminal_model.dart';
import 'widgets/reconnect_indicators.dart'
    show DisconnectedIndicator, ReconnectingIndicator;

String? herdrTabIdFromPaneId(String paneId) {
  final segments = paneId.split(':');
  if (segments.length >= 3) return segments.take(2).join(':');
  return null;
}

String herdrPaneSegmentLabel(String paneId, AppLocalizations l10n) {
  final last = paneId.split(':').last;
  final digits = last.replaceAll(RegExp(r'\D'), '');
  final index = int.tryParse(digits) ?? 0;
  return l10n.termPaneLabel(index);
}

class BreadcrumbData {
  final String session;
  final String? window;
  final String? pane;
  final VoidCallback? onSessionTap;
  final VoidCallback? onWindowTap;
  final VoidCallback? onPaneTap;

  const BreadcrumbData({
    required this.session,
    this.window,
    this.pane,
    this.onSessionTap,
    this.onWindowTap,
    this.onPaneTap,
  });
}

BreadcrumbData buildTmuxBreadcrumb({
  required TmuxState tmuxState,
  required bool isDisconnected,
  required String fallbackSessionName,
  required AppLocalizations l10n,
  required VoidCallback? onSessionTap,
  required VoidCallback? onWindowTap,
  required VoidCallback? onPaneTap,
}) {
  final activePane = tmuxState.activePane;
  return BreadcrumbData(
    session: isDisconnected
        ? (fallbackSessionName.isNotEmpty
              ? fallbackSessionName
              : (tmuxState.activeSessionName ?? ''))
        : (tmuxState.activeSessionName ?? ''),
    window: isDisconnected ? null : (tmuxState.activeWindow?.name ?? ''),
    pane: isDisconnected || activePane == null
        ? null
        : l10n.termPaneLabel(activePane.index),
    onSessionTap: isDisconnected ? null : onSessionTap,
    onWindowTap: isDisconnected ? null : onWindowTap,
    onPaneTap: isDisconnected ? null : onPaneTap,
  );
}

BreadcrumbData buildHerdrBreadcrumb({
  required String? workspaceLabel,
  required String? tabId,
  required String? tabLabel,
  required String? paneId,
  required String fallbackSessionName,
  required AppLocalizations l10n,
  required VoidCallback onSessionTap,
  required VoidCallback onWindowTap,
  required VoidCallback onPaneTap,
}) {
  return BreadcrumbData(
    session: workspaceLabel ?? fallbackSessionName,
    window: tabId != null ? (tabLabel ?? tabId) : null,
    pane: paneId != null ? herdrPaneSegmentLabel(paneId, l10n) : null,
    onSessionTap: onSessionTap,
    onWindowTap: onWindowTap,
    onPaneTap: onPaneTap,
  );
}

class BreadcrumbItem extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isActive;
  final bool isSelected;
  final VoidCallback? onTap;

  const BreadcrumbItem({
    super.key,
    required this.label,
    this.icon,
    this.isActive = false,
    this.isSelected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final ink = isActive
        ? tokens.accentInk
        : isSelected
        ? tokens.t1
        : tokens.t2;
    final content = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 13,
              color: isActive ? tokens.accentInk : tokens.t3,
            ),
            const SizedBox(width: 4),
          ],
          Text(
            label.isEmpty ? '...' : label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tokens.textMeta.copyWith(
              color: ink,
              fontWeight: isActive || isSelected
                  ? FontWeight.w600
                  : FontWeight.w400,
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down, size: 14, color: tokens.t4),
          ],
        ],
      ),
    );
    if (onTap == null) return content;
    return MuxPress(
      borderRadius: MuxRadii.rChip,
      onTap: onTap,
      semanticLabel: label,
      child: content,
    );
  }
}

class BreadcrumbSeparator extends StatelessWidget {
  const BreadcrumbSeparator({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Text(
        '/',
        style: context.mux.textMeta.copyWith(color: context.mux.t4),
      ),
    );
  }
}

class TerminalBreadcrumbHeader extends StatelessWidget {
  final BreadcrumbData data;
  final TerminalMode mode;
  final VoidCallback onExitToNormalMode;
  final bool isZoomed;
  final double effectiveZoom;
  final ValueListenable<int> latencyNotifier;
  final SshState sshState;
  final int queuedCount;
  final VoidCallback onRetryNow;
  final ValueListenable<int?> reconnectCountdown;
  final GlobalKey reconnectIndicatorKey;
  final VoidCallback onToggleReconnectPanel;
  final bool canSendSpecialKey;
  final VoidCallback? onFileBrowser;
  final VoidCallback onMenuOpen;
  final VoidCallback onSettingsOpen;
  final String? paneCountBadge;
  final VoidCallback? onPaneSwitcherTap;
  final VoidCallback? onNewWindow;

  const TerminalBreadcrumbHeader({
    super.key,
    required this.data,
    required this.mode,
    required this.onExitToNormalMode,
    required this.isZoomed,
    required this.effectiveZoom,
    required this.latencyNotifier,
    required this.sshState,
    required this.queuedCount,
    required this.onRetryNow,
    required this.reconnectCountdown,
    required this.reconnectIndicatorKey,
    required this.onToggleReconnectPanel,
    required this.canSendSpecialKey,
    this.onFileBrowser,
    required this.onMenuOpen,
    required this.onSettingsOpen,
    this.paneCountBadge,
    this.onPaneSwitcherTap,
    this.onNewWindow,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final l10n = context.l10n;
    final media = MediaQuery.of(context);
    final slim = media.viewInsets.bottom > 0 || media.size.height < 520;
    final contextParts = [
      if (data.window != null && data.window!.isNotEmpty) data.window!,
      if (data.pane != null && data.pane!.isNotEmpty) data.pane!,
    ];
    final canPop = Navigator.canPop(context);
    final switcherTap =
        onPaneSwitcherTap ?? data.onPaneTap ?? data.onSessionTap;

    final leading = canPop
        ? const MuxTopBarBackButton()
        : switcherTap == null
        ? null
        : MuxIconButton(
            icon: Icons.grid_view_rounded,
            tooltip: l10n.termSelectPane,
            onPressed: switcherTap,
          );

    final actions = <Widget>[
      MuxIconButton(
        icon: Icons.settings,
        tooltip: l10n.termSettings,
        onPressed: onSettingsOpen,
      ),
      MuxIconButton(
        icon: Icons.more_horiz,
        tooltip: l10n.termTerminalOptions,
        onPressed: onMenuOpen,
      ),
      if (onNewWindow != null)
        MuxIconButton(
          icon: Icons.add,
          tooltip: l10n.termNewWindow,
          onPressed: onNewWindow,
        ),
    ];

    final statusRow = SizedBox(
      height: 34,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    if (data.window != null) ...[
                      BreadcrumbItem(
                        label: data.window!,
                        icon: Icons.tab,
                        isSelected: true,
                        onTap: data.onWindowTap,
                      ),
                    ],
                    if (data.window != null && data.pane != null)
                      const BreadcrumbSeparator(),
                    if (data.pane != null)
                      BreadcrumbItem(
                        label: data.pane!,
                        icon: Icons.terminal,
                        onTap: data.onPaneTap,
                      ),
                  ],
                ),
              ),
            ),
            if (mode == TerminalMode.normal &&
                canSendSpecialKey &&
                onFileBrowser != null)
              Padding(
                padding: const EdgeInsets.only(left: 4),
                child: MuxIconButton(
                  icon: Icons.folder_outlined,
                  tooltip: l10n.termFileBrowser,
                  onPressed: onFileBrowser,
                  size: 34,
                  iconSize: 17,
                ),
              ),
            if (mode != TerminalMode.normal)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: MuxPress(
                  borderRadius: MuxRadii.rChip,
                  onTap: onExitToNormalMode,
                  semanticLabel: l10n.termTapReturnNormal,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: tokens.warnTint,
                      borderRadius: BorderRadius.circular(MuxRadii.rChip),
                      border: Border.all(color: tokens.warnBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          mode == TerminalMode.scrollSend
                              ? Icons.swipe_up
                              : Icons.unfold_more,
                          size: 12,
                          color: tokens.warnInk,
                        ),
                        const SizedBox(width: 3),
                        Icon(Icons.close, size: 12, color: tokens.warnInk),
                      ],
                    ),
                  ),
                ),
              ),
            if (isZoomed)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: tokens.warnTint,
                    borderRadius: BorderRadius.circular(MuxRadii.rChip),
                  ),
                  child: Text(
                    '${(effectiveZoom * 100).round()}%',
                    style: tokens.textCap.copyWith(color: tokens.warnInk),
                  ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ValueListenableBuilder<int>(
                valueListenable: latencyNotifier,
                builder: (context, latency, _) => sshState.isReconnecting
                    ? ReconnectingIndicator(
                        key: reconnectIndicatorKey,
                        countdown: reconnectCountdown,
                        isWaitingForNetwork: sshState.isWaitingForNetwork,
                        attempt: sshState.reconnectAttempt,
                        onTap: onToggleReconnectPanel,
                      )
                    : sshState.isConnected
                    ? LatencyIndicator(latency: latency)
                    : DisconnectedIndicator(
                        queuedCount: queuedCount,
                        onReconnectNow: onRetryNow,
                      ),
              ),
            ),
          ],
        ),
      ),
    );

    return MuxTopBar(
      title: data.session,
      subtitle: contextParts.isEmpty ? null : contextParts.join(' · '),
      countBadge: paneCountBadge,
      leading: leading,
      actions: actions,
      onTitleTap: onPaneSwitcherTap ?? data.onSessionTap,
      bottom: slim
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(34),
              child: statusRow,
            ),
    );
  }
}
