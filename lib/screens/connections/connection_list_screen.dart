import 'dart:developer' as developer;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../navigation/current_tab_provider.dart' show currentTabProvider;
import '../../providers/active_session_provider.dart'
    show activeSessionsProvider;
import '../../providers/connection_provider.dart'
    show
        Connection,
        ConnectionsState,
        connectionSearchProvider,
        connectionsProvider,
        filteredConnectionsProvider;
import '../../services/keychain/secure_storage.dart' show SecureStorageService;
import '../../services/ssh/ssh_client.dart' show SshClient;
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart' show MuxTone;
import '../../widgets/mux_button.dart';
import '../../widgets/mux_sheet.dart' show showMuxConfirm;
import '../../widgets/mux_toast.dart' show showMuxToast;
import '../../widgets/mux_top_bar.dart';

import '../terminal/terminal_screen.dart' show TerminalScreen;
import 'connection_card.dart' show ConnectionCard;
import 'connection_form_screen.dart' show ConnectionFormScreen;
import 'connection_list_states.dart'
    show buildConnectionEmptyState, buildConnectionNoResultsState;
import 'connection_search_field.dart' show SearchField;
import 'connection_sort_sheet.dart' show showSortDialog;

/// 検索バーの表示状態を管理するNotifier
///
/// 定義と使用がこのファイル内で完結するため private のまま維持。
class _SearchVisibleNotifier extends Notifier<bool> {
  @override
  bool build() => false;

  void toggle() => state = !state;
  void hide() => state = false;
}

final _searchVisibleProvider = NotifierProvider<_SearchVisibleNotifier, bool>(
  () {
    return _SearchVisibleNotifier();
  },
);

/// 接続一覧画面
class ConnectionsScreen extends ConsumerWidget {
  final Future<SshClient> Function(Connection connection)? sshClientFactory;

  const ConnectionsScreen({super.key, this.sshClientFactory});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final connectionsState = ref.watch(connectionsProvider);
    final filteredConnections = ref.watch(filteredConnectionsProvider);
    final isSearchVisible = ref.watch(_searchVisibleProvider);
    final searchQuery = ref.watch(connectionSearchProvider);

    developer.log(
      'ConnectionsScreen.build() - connections: ${connectionsState.connections.length}, isLoading: ${connectionsState.isLoading}',
      name: 'ConnectionsScreen',
    );

    return Scaffold(
      appBar: _buildTopBar(context, ref, isSearchVisible),
      body: Column(
        children: [
          if (isSearchVisible)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                MuxSpacing.pagePad,
                12,
                MuxSpacing.pagePad,
                4,
              ),
              child: SearchField(
                initialValue: searchQuery,
                onChanged: (value) {
                  ref.read(connectionSearchProvider.notifier).setQuery(value);
                },
                onClear: () {
                  ref.read(connectionSearchProvider.notifier).clear();
                  ref.read(_searchVisibleProvider.notifier).hide();
                },
              ),
            ),
          Expanded(
            child: _buildBody(
              context,
              ref,
              connectionsState,
              filteredConnections,
            ),
          ),
        ],
      ),
    );
  }

  MuxTopBar _buildTopBar(
    BuildContext context,
    WidgetRef ref,
    bool isSearchVisible,
  ) {
    final tokens = context.mux;
    return MuxTopBar(
      title: context.l10n.connTitle,
      actions: [
        MuxIconButton(
          icon: isSearchVisible ? Icons.search_off : Icons.search,
          color: isSearchVisible ? tokens.accentInk : null,
          tooltip: isSearchVisible
              ? context.l10n.connCloseSearch
              : context.l10n.connSearch,
          onPressed: () {
            final wasVisible = isSearchVisible;
            ref.read(_searchVisibleProvider.notifier).toggle();
            if (wasVisible) {
              // 検索を閉じる際にクエリをクリア
              ref.read(connectionSearchProvider.notifier).clear();
            }
          },
        ),
        MuxIconButton(
          icon: Icons.sort,
          tooltip: context.l10n.connSort,
          onPressed: () => showSortDialog(context, ref),
        ),
        MuxIconButton(
          icon: Icons.settings,
          tooltip: context.l10n.connSettings,
          onPressed: () => _openSettings(context, ref),
        ),
        MuxIconButton(
          icon: Icons.add,
          color: tokens.accentInk,
          tooltip: context.l10n.connAddTitle,
          onPressed: () => _addConnection(context, ref),
        ),
      ],
    );
  }

  void _openSettings(BuildContext context, WidgetRef ref) {
    // 設定タブに切り替え（中立モジュール経由・home シムには依存しない）
    ref.read(currentTabProvider.notifier).setTab(3);
  }

  Widget _buildBody(
    BuildContext context,
    WidgetRef ref,
    ConnectionsState state,
    List<Connection> filteredConnections,
  ) {
    if (state.isLoading) {
      return Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            color: context.mux.t3,
          ),
        ),
      );
    }

    if (state.error != null) {
      return _buildErrorState(context, ref, state.error!);
    }

    if (state.connections.isEmpty) {
      return buildConnectionEmptyState(
        context,
        onAdd: () => _addConnection(context, ref),
      );
    }

    if (filteredConnections.isEmpty) {
      return buildConnectionNoResultsState(
        context,
        onClearSearch: () {
          ref.read(connectionSearchProvider.notifier).clear();
          ref.read(_searchVisibleProvider.notifier).hide();
        },
      );
    }

    final tokens = context.mux;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
        MuxSpacing.pagePad,
        12,
        MuxSpacing.pagePad,
        24,
      ),
      itemCount: filteredConnections.length,
      separatorBuilder: (context, index) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Container(height: 1, color: tokens.l1),
      ),
      itemBuilder: (context, index) {
        final connection = filteredConnections[index];
        return KeyedSubtree(
          key: ValueKey(connection.id),
          child: RepaintBoundary(
            child: ConnectionCard(
              connection: connection,
              sshClientFactory: sshClientFactory,
              onConnect: (sessionName, {sessionId}) => _connectToServer(
                context,
                ref,
                connection,
                sessionName,
                sessionId: sessionId,
              ),
              onEdit: () => _editConnection(context, ref, connection),
              onDelete: () => _deleteConnection(context, ref, connection),
            ),
          ),
        );
      },
    );
  }

  Widget _buildErrorState(BuildContext context, WidgetRef ref, String error) {
    final tokens = context.mux;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: tokens.bad),
            const SizedBox(height: MuxSpacing.gapLg),
            Text(
              context.l10n.connLoadError,
              textAlign: TextAlign.center,
              style: tokens.textTitle,
            ),
            const SizedBox(height: MuxSpacing.gapSm),
            Text(error, textAlign: TextAlign.center, style: tokens.textMeta),
            const SizedBox(height: MuxSpacing.gapLg),
            MuxButton(
              label: context.l10n.connRetry,
              icon: Icons.refresh,
              variant: MuxButtonVariant.primary,
              onPressed: () => ref.read(connectionsProvider.notifier).reload(),
            ),
          ],
        ),
      ),
    );
  }

  void _addConnection(BuildContext context, WidgetRef ref) async {
    developer.log(
      '_addConnection() - navigating to ConnectionFormScreen',
      name: 'ConnectionsScreen',
    );
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (context) => const ConnectionFormScreen()),
    );
    developer.log('_addConnection() - returned', name: 'ConnectionsScreen');
    // No invalidate: ConnectionsNotifier.add() already updates state directly,
    // so the list reflects the new entry immediately via ref.watch.
  }

  void _editConnection(
    BuildContext context,
    WidgetRef ref,
    Connection connection,
  ) async {
    developer.log(
      '_editConnection() - navigating to ConnectionFormScreen for ${connection.id}',
      name: 'ConnectionsScreen',
    );
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => ConnectionFormScreen(connectionId: connection.id),
      ),
    );
    developer.log('_editConnection() - returned', name: 'ConnectionsScreen');
    // No invalidate: ConnectionsNotifier.update() already updates state directly,
    // so the list reflects the change immediately via ref.watch.
  }

  Future<void> _deleteConnection(
    BuildContext context,
    WidgetRef ref,
    Connection connection,
  ) async {
    final confirmed = await showMuxConfirm(
      context,
      title: context.l10n.connDeleteConfirmTitle,
      message: context.l10n.connDeleteConfirmMessage(connection.name),
      confirmLabel: context.l10n.connDelete,
      cancelLabel: context.l10n.connCancel,
      destructive: true,
    );

    if (confirmed) {
      final storage = SecureStorageService();
      await storage.deletePassword(connection.id);
      // ジャンプホストの認証情報も全 hop 分削除する（MR-4・🤝2 orphan 対応）。
      await storage.deleteProxyPassword(connection.id);
      await ref.read(connectionsProvider.notifier).remove(connection.id);

      if (context.mounted) {
        showMuxToast(
          context,
          message: context.l10n.connDeletedMessage(connection.name),
          tone: MuxTone.ok,
        );
      }
    }
  }

  void _connectToServer(
    BuildContext context,
    WidgetRef ref,
    Connection connection,
    String? sessionName, {
    String? sessionId,
  }) {
    ref.read(connectionsProvider.notifier).updateLastConnected(connection.id);
    // 既存セッションを開く場合は最終アクセス日時を更新
    if (sessionName != null) {
      ref
          .read(activeSessionsProvider.notifier)
          .touchSession(connection.id, sessionName, sessionId: sessionId);
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => TerminalScreen(
          connectionId: connection.id,
          sessionName: sessionName,
          sessionId: sessionId,
        ),
      ),
    );
  }
}
