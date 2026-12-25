import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../navigation/current_tab_provider.dart';
import '../../../providers/active_session_provider.dart';
import '../../../providers/connection_provider.dart';
import '../../../providers/notification_panes_provider.dart';
import '../../../services/tmux/tmux_models.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_press.dart';
import '../../../widgets/mux_top_bar.dart';
import '../../terminal/terminal_screen.dart';
import 'alert_pane_card.dart';

enum _AlertFlagFilter {
  all(null),
  bell(TmuxWindowFlag.bell),
  activity(TmuxWindowFlag.activity),
  silence(TmuxWindowFlag.silence);

  const _AlertFlagFilter(this.flag);

  final TmuxWindowFlag? flag;
}

// IndexedStack mounts Alerts before the saved connections have loaded.
final _alertsReady = Provider<bool>(
  (ref) =>
      ref.watch(currentTabProvider) == 3 &&
      !ref.watch(connectionsProvider.select((s) => s.isLoading)),
);

class NotificationPanesScreen extends ConsumerStatefulWidget {
  const NotificationPanesScreen({super.key});

  @override
  ConsumerState<NotificationPanesScreen> createState() =>
      _NotificationPanesScreenState();
}

class _NotificationPanesScreenState
    extends ConsumerState<NotificationPanesScreen> {
  bool _isRefreshing = false;
  _AlertFlagFilter _filter = _AlertFlagFilter.all;

  @override
  void initState() {
    super.initState();
    ref.listenManual(_alertsReady, (_, ready) {
      if (!ready) return;
      Future.microtask(() {
        if (mounted && ref.read(_alertsReady)) _refresh();
      });
    }, fireImmediately: true);
  }

  Future<void> _refresh() async {
    if (_isRefreshing) return;
    setState(() => _isRefreshing = true);
    try {
      await ref.read(alertPanesProvider.notifier).refresh();
    } finally {
      if (mounted) {
        setState(() => _isRefreshing = false);
      }
    }
  }

  Future<void> _openAlertPane(AlertPane alert) async {
    final notifier = ref.read(alertPanesProvider.notifier);

    final windowKey = alert.windowKey;
    final currentPanes = ref.read(alertPanesProvider).alertPanes;
    for (final a in currentPanes) {
      if (a.windowKey == windowKey) {
        notifier.dismiss(a.key);
      }
    }

    notifier.clearWindowFlag(alert);

    ref
        .read(activeSessionsProvider.notifier)
        .addOrUpdateSession(
          connectionId: alert.connectionId,
          connectionName: alert.connectionName,
          host: alert.host,
          sessionName: alert.sessionName,
          sessionId: alert.sessionId,
          windowCount: 0,
          isAttached: true,
          lastWindowIndex: alert.windowIndex,
          lastPaneId: alert.paneId,
        );

    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TerminalScreen(
          connectionId: alert.connectionId,
          sessionName: alert.sessionName,
          sessionId: alert.sessionId,
          lastWindowIndex: alert.windowIndex,
          lastPaneId: alert.paneId,
        ),
      ),
    );
  }

  void _dismissAlert(AlertPane alert) {
    final notifier = ref.read(alertPanesProvider.notifier);
    notifier.dismiss(alert.key);
    notifier.clearWindowFlag(alert);
  }

  @override
  Widget build(BuildContext context) {
    final alertState = ref.watch(alertPanesProvider);
    final tokens = context.mux;
    final alerts = alertState.alertPanes
        .where(
          (alert) => _filter.flag == null || alert.primaryFlag == _filter.flag,
        )
        .toList(growable: false);
    final totalAlerts = alertState.alertPanes.length;
    final counts = <_AlertFlagFilter, int>{
      for (final filter in _AlertFlagFilter.values)
        filter: filter.flag == null
            ? totalAlerts
            : alertState.alertPanes
                  .where((alert) => alert.primaryFlag == filter.flag)
                  .length,
    };

    return Scaffold(
      appBar: MuxTopBar(
        title: context.l10n.notifAlerts,
        countBadge: totalAlerts == 0 ? null : '$totalAlerts',
        actions: [_buildRefreshAction(context)],
        bottom: _AlertFilterBar(
          selected: _filter,
          counts: counts,
          onSelected: (filter) => setState(() => _filter = filter),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        color: tokens.accent,
        backgroundColor: tokens.bg3,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            if (alertState.isLoading && alertState.alertPanes.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: tokens.t3,
                    ),
                  ),
                ),
              )
            else if (alerts.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyState(context),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate((context, index) {
                  final alert = alerts[index];
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AlertPaneCard(
                        alert: alert,
                        onTap: () => _openAlertPane(alert),
                        onDismiss: () => _dismissAlert(alert),
                      ),
                      if (index < alerts.length - 1)
                        Container(
                          height: 1,
                          margin: const EdgeInsets.only(left: 62),
                          color: tokens.l1,
                        ),
                    ],
                  );
                }, childCount: alerts.length),
              ),
            const SliverToBoxAdapter(child: SizedBox(height: 80)),
          ],
        ),
      ),
    );
  }

  Widget _buildRefreshAction(BuildContext context) {
    final tokens = context.mux;
    final label = context.l10n.notifRefreshAlerts;
    final button = MuxIconButton(
      icon: Icons.refresh,
      tooltip: label,
      color: _isRefreshing ? tokens.bg3 : null,
      onPressed: _isRefreshing ? null : _refresh,
    );
    if (!_isRefreshing) return button;
    return Stack(
      alignment: Alignment.center,
      children: [
        button,
        IgnorePointer(
          child: SizedBox(
            width: 17,
            height: 17,
            child: CircularProgressIndicator(strokeWidth: 2, color: tokens.t3),
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final tokens = context.mux;
    final icon = switch (_filter) {
      _AlertFlagFilter.all || _AlertFlagFilter.bell => Icons.notifications_none,
      _AlertFlagFilter.activity => Icons.trending_up,
      _AlertFlagFilter.silence => Icons.notifications_off_outlined,
    };
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: tokens.t3),
            const SizedBox(height: 12),
            Text(
              context.l10n.notifNoAlerts,
              textAlign: TextAlign.center,
              style: tokens.textSub.copyWith(color: tokens.t1),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.notifAllPanesQuiet,
              textAlign: TextAlign.center,
              style: tokens.textMeta,
            ),
          ],
        ),
      ),
    );
  }
}

class _AlertFilterBar extends StatelessWidget implements PreferredSizeWidget {
  const _AlertFilterBar({
    required this.selected,
    required this.counts,
    required this.onSelected,
  });

  final _AlertFlagFilter selected;
  final Map<_AlertFlagFilter, int> counts;
  final ValueChanged<_AlertFlagFilter> onSelected;

  @override
  Size get preferredSize => const Size.fromHeight(45);

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    return Container(
      height: 45,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.l1)),
      ),
      child: Row(
        children: [
          for (final filter in _AlertFlagFilter.values)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _AlertFilterPlate(
                  filter: filter,
                  count: counts[filter] ?? 0,
                  selected: filter == selected,
                  onTap: () => onSelected(filter),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AlertFilterPlate extends StatelessWidget {
  const _AlertFilterPlate({
    required this.filter,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  final _AlertFlagFilter filter;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final label = switch (filter) {
      _AlertFlagFilter.all => context.l10n.notifFilterAll,
      _AlertFlagFilter.bell => context.l10n.notifFlagBell,
      _AlertFlagFilter.activity => context.l10n.notifFlagActivity,
      _AlertFlagFilter.silence => context.l10n.notifFlagSilence,
    };

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: MuxPress(
        borderRadius: MuxRadii.rCtl,
        onTap: onTap,
        child: ExcludeSemantics(
          child: SizedBox(
            height: 44,
            child: Center(
              child: AnimatedContainer(
                duration: MuxMotion.pressFade,
                curve: MuxMotion.out,
                height: 32,
                width: double.infinity,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? tokens.fill3 : null,
                  borderRadius: BorderRadius.circular(MuxRadii.rCtl),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tokens.textMeta.copyWith(
                          color: selected ? tokens.t1 : tokens.t3,
                          fontWeight: selected
                              ? FontWeight.w600
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                    if (count > 0) ...[
                      const SizedBox(width: 4),
                      Text(
                        '$count',
                        maxLines: 1,
                        style: tokens.textMeta.copyWith(
                          color: selected ? tokens.t2 : tokens.t3,
                          fontWeight: FontWeight.w500,
                          fontFeatures: const [ui.FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
