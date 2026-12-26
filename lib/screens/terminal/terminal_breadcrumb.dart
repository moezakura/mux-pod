import 'dart:ui' as ui;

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
    final iconInk = isActive ? tokens.accentInk : tokens.t3;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(
        minWidth: MuxSizes.ctlH,
        minHeight: MuxSizes.ctlH,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final showIcon = icon != null && constraints.maxWidth >= 56;
          final showArrow = onTap != null && constraints.maxWidth >= 30;
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: showIcon ? 6 : 4),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showIcon) ...[
                  Icon(icon, size: 15, color: iconInk),
                  const SizedBox(width: 5),
                ],
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 160),
                    child: Text(
                      label.isEmpty ? '...' : label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tokens.textMeta.copyWith(
                        color: ink,
                        fontWeight: isActive || isSelected
                            ? FontWeight.w500
                            : FontWeight.w400,
                      ),
                    ),
                  ),
                ),
                if (showArrow) ...[
                  const SizedBox(width: 2),
                  Icon(Icons.expand_more_rounded, size: 14, color: tokens.t4),
                ],
              ],
            ),
          );
        },
      ),
    );
    if (onTap == null) return content;
    return MuxPress(
      borderRadius: MuxRadii.rCtl,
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
      padding: const EdgeInsets.symmetric(horizontal: 1),
      child: Icon(Icons.chevron_right_rounded, size: 15, color: context.mux.t4),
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

    final showWindow = data.window != null && data.window!.isNotEmpty;
    final showPane = data.pane != null && data.pane!.isNotEmpty;
    final statusRow = Container(
      height: MuxSizes.ctlH,
      foregroundDecoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.l1, width: 1)),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          var statusMaxWidth = (constraints.maxWidth * 0.62)
              .clamp(44.0, 240.0)
              .toDouble();
          final breadcrumbReserveWidth = (constraints.maxWidth - 130.0)
              .clamp(44.0, 240.0)
              .toDouble();
          if (breadcrumbReserveWidth < statusMaxWidth) {
            statusMaxWidth = breadcrumbReserveWidth;
          }
          return Row(
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: LayoutBuilder(
                    builder: (context, breadcrumbConstraints) {
                      final available = breadcrumbConstraints.maxWidth;
                      final remainingForPane =
                          (available - (showWindow ? 17.0 : 0.0)).clamp(
                            0.0,
                            available,
                          );
                      final minPaneWidth = remainingForPane.clamp(
                        0.0,
                        MuxSizes.ctlH,
                      );
                      var paneMaxWidth = available * 0.62;
                      if (paneMaxWidth > remainingForPane) {
                        paneMaxWidth = remainingForPane;
                      }
                      if (paneMaxWidth < minPaneWidth) {
                        paneMaxWidth = minPaneWidth;
                      }
                      if (paneMaxWidth > 200.0) {
                        paneMaxWidth = 200.0;
                      }
                      return Row(
                        children: [
                          if (showWindow)
                            Flexible(
                              child: BreadcrumbItem(
                                label: data.window!,
                                icon: Icons.tab,
                                isSelected: !showPane,
                                onTap: data.onWindowTap,
                              ),
                            ),
                          if (showWindow && showPane)
                            const BreadcrumbSeparator(),
                          if (showPane)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: paneMaxWidth,
                              ),
                              child: BreadcrumbItem(
                                label: data.pane!,
                                icon: Icons.terminal,
                                isSelected: true,
                                onTap: data.onPaneTap,
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
              if (mode == TerminalMode.normal &&
                  canSendSpecialKey &&
                  onFileBrowser != null)
                MuxIconButton(
                  icon: Icons.folder_outlined,
                  tooltip: l10n.termFileBrowser,
                  onPressed: onFileBrowser,
                ),
              if (mode != TerminalMode.normal)
                Tooltip(
                  message: l10n.termTapReturnNormal,
                  child: MuxPress(
                    borderRadius: MuxRadii.rCtl,
                    onTap: onExitToNormalMode,
                    semanticLabel: l10n.termTapReturnNormal,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        minWidth: MuxSizes.ctlH,
                        minHeight: MuxSizes.ctlH,
                      ),
                      child: Center(
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 8),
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
                                size: 13,
                                color: tokens.warnInk,
                              ),
                              const SizedBox(width: 3),
                              Icon(
                                Icons.close,
                                size: 13,
                                color: tokens.warnInk,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              if (isZoomed)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: MuxSizes.ctlH,
                    minHeight: MuxSizes.ctlH,
                  ),
                  child: Center(
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      decoration: BoxDecoration(
                        color: tokens.fill2,
                        borderRadius: BorderRadius.circular(MuxRadii.rChip),
                      ),
                      child: Center(
                        child: Text(
                          '${(effectiveZoom * 100).round()}%',
                          style: tokens.textCap.copyWith(
                            color: tokens.t2,
                            fontFeatures: const [
                              ui.FontFeature.tabularFigures(),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ConstrainedBox(
                constraints: BoxConstraints(
                  minWidth: MuxSizes.ctlH,
                  minHeight: MuxSizes.ctlH,
                  maxWidth: statusMaxWidth,
                ),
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
              const SizedBox(width: 4),
            ],
          );
        },
      ),
    );

    return MuxTopBar(
      title: data.session,
      countBadge: paneCountBadge,
      leading: leading,
      actions: actions,
      onTitleTap: onPaneSwitcherTap ?? data.onSessionTap,
      bottom: slim
          ? null
          : PreferredSize(
              preferredSize: const Size.fromHeight(MuxSizes.ctlH),
              child: statusRow,
            ),
    );
  }
}
