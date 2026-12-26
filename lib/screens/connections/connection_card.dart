import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/active_session_provider.dart'
    show ActiveSession, activeSessionsProvider;
import '../../providers/connection_provider.dart' show Connection;
import '../../providers/key_provider.dart' show isKeyDamaged, keysProvider;
import '../../providers/settings_provider.dart' show settingsProvider;
import '../../services/backend/backend_type.dart' show BackendType;
import '../../services/connection_error.dart' show SshConnectionError;
import '../../services/ssh/ssh_authentication_error.dart'
    show SshAuthenticationError;
import '../../services/background/bell_controller.dart';
import '../../services/background/bell_monitor.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_switch.dart';
import '../../services/backend/domain/multiplexer_backend.dart'
    show MultiplexerBackendKind;
import '../../services/backend/domain/multiplexer_session.dart'
    show MultiplexerSession;
import '../../services/herdr/herdr_models.dart' show HerdrSnapshot;
import '../../services/herdr/herdr_to_domain.dart';
import '../../services/ssh/ssh_client.dart' show SshClient;
import '../../services/tmux/tmux_models.dart' show TmuxSession;
import '../../services/tmux/tmux_to_domain.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart' show MuxTone;
import '../../widgets/mux_sheet.dart' show showMuxConfirm, showMuxSheet;
import '../../widgets/mux_toast.dart' show showMuxToast;

import 'connection_card_header.dart' show CardHeader;
import 'connection_new_session_dialog.dart' show NewSessionDialog;
import 'connection_session_operations.dart' show ConnectionSessionOperations;
import 'connection_sessions_panel.dart' show ExpandedSessionsPanel;

/// 接続カード（展開可能、tmux セッション / herdr workspace 表示）。
///
/// P3 分割: private `_ConnectionCard` から素の public に昇格
/// （feature 内部利用。分割に伴う公開化）。
class ConnectionCard extends ConsumerStatefulWidget {
  final Connection connection;
  final Future<SshClient> Function(Connection connection)? sshClientFactory;
  final void Function(String? sessionName, {String? sessionId}) onConnect;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const ConnectionCard({
    super.key,
    required this.connection,
    this.sshClientFactory,
    required this.onConnect,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  ConsumerState<ConnectionCard> createState() => ConnectionCardState();
}

class ConnectionCardState extends ConsumerState<ConnectionCard> {
  /// セッション操作の協調オブジェクト（ref 非依存・戻り値受領）。
  final ConnectionSessionOperations _operations = ConnectionSessionOperations();

  bool _isExpanded = false;
  bool _isLoadingSessions = false;
  List<TmuxSession> _sessions = [];
  String? _sessionError;

  /// herdr 接続のスナップショット（T16/Q-05: workspace 一覧表示 + mutation 後同期用）。
  HerdrSnapshot? _herdrSnapshot;

  int _loadGeneration = 0;

  @override
  void didUpdateWidget(covariant ConnectionCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final targetChanged = _targetChanged(
      oldWidget.connection,
      widget.connection,
    );
    final reconnected =
        oldWidget.connection.lastConnectedAt !=
        widget.connection.lastConnectedAt;
    if (!targetChanged &&
        !(reconnected && (_sessionError != null || _isLoadingSessions))) {
      return;
    }
    _loadGeneration++;
    _sessions = const [];
    _herdrSnapshot = null;
    _sessionError = null;
    _isLoadingSessions = _isExpanded;
    if (!_isExpanded) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_isExpanded) {
        _fetchSessions();
      } else {
        _isLoadingSessions = false;
      }
    });
  }

  bool _targetChanged(Connection a, Connection b) {
    return a.host != b.host ||
        a.port != b.port ||
        a.username != b.username ||
        a.authMethod != b.authMethod ||
        a.keyId != b.keyId ||
        a.multiplexer != b.multiplexer ||
        a.proxy != b.proxy ||
        a.keepAliveTimeoutSeconds != b.keepAliveTimeoutSeconds;
  }

  String _sessionErrorText(Object error) {
    if (error is SshConnectionError) return error.message;
    if (error is SshAuthenticationError) return error.message;
    return context.l10n.connTestError(error.toString());
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    // アクティブセッションからこの接続のセッション情報を取得
    final activeSessionsState = ref.watch(activeSessionsProvider);
    final activeSessions = activeSessionsState.getSessionsForConnection(
      widget.connection.id,
    );
    final hasActiveSessions = activeSessions.isNotEmpty;

    // 破損キー（秘密鍵を読み出せない鍵）を参照している接続かどうか
    final keysState = ref.watch(keysProvider);
    final hasDamagedKey = isKeyDamaged(keysState, widget.connection.keyId);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Card Header
        CardHeader(
          connection: widget.connection,
          isExpanded: _isExpanded,
          hasActiveSessions: hasActiveSessions,
          hasDamagedKey: hasDamagedKey,
          onTap: _toggleExpand,
        ),
        if (_isExpanded) ...[
          Padding(
            padding: const EdgeInsets.only(left: 62),
            child: Container(height: 1, color: tokens.l1),
          ),
          _buildExpandedContent(activeSessions),
          if (Platform.isAndroid && _backendKind == MultiplexerBackendKind.tmux)
            _bellSwitch(),
        ],
      ],
    );
  }

  /// 接続の backend 種別（表示側の backend 固有分岐用）。
  MultiplexerBackendKind get _backendKind {
    return switch (widget.connection.multiplexer.backend) {
      BackendType.tmux => MultiplexerBackendKind.tmux,
      BackendType.herdr => MultiplexerBackendKind.herdr,
    };
  }

  Widget _bellSwitch() {
    final id = widget.connection.id;
    final status = ref.watch(bellProvider.select((values) => values[id]));
    final enabled = status != null && status != BellStatus.denied;
    final labels = context.l10n;
    return MuxRow(
      leading: const Icon(Icons.notifications_none),
      title: labels.bellBackground,
      subtitle: switch (status) {
        BellStatus.offline => labels.termWaitingForNetwork,
        BellStatus.failed => labels.termConnectionFailedTitle,
        BellStatus.retrying => labels.termReconnecting,
        BellStatus.listening => labels.bellListening,
        BellStatus.denied => labels.bellPermission,
        BellStatus.starting => labels.termReconnecting,
        null => null,
      },
      trailing: MuxSwitch(
        value: enabled,
        semanticLabel: labels.bellBackground,
        onChanged: (value) => ref.read(bellProvider.notifier).toggle(id, value),
      ),
    );
  }

  void _toggleExpand() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
    // 展開時にセッション/スナップショット情報をフェッチ
    if (!_isExpanded) return;
    final isHerdr = _backendKind == MultiplexerBackendKind.herdr;
    if (isHerdr) {
      if (_herdrSnapshot == null && !_isLoadingSessions) {
        _fetchSessions();
      }
    } else if (_sessions.isEmpty && !_isLoadingSessions) {
      _fetchSessions();
    }
  }

  /// セッション一覧を取得し、状態と provider へ反映する。
  ///
  /// 接続（[ConnectionSessionOperations.connect]）は呼び出し時に行い、
  /// 戻り値（snapshot / raw sessions）をこの State が受領して
  /// `updateSessionsFromDomain` へ渡す（operations は ref 非依存）。
  Future<void> _fetchSessions() async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoadingSessions = true;
      _sessionError = null;
    });

    SshClient? client;
    try {
      client = await _operations.connect(
        connection: widget.connection,
        factory: widget.sshClientFactory,
        l10n: context.l10n,
        // 経路②の keepalive 上書き値（接続個別 > 全体設定・🤝3）。
        globalKeepAliveTimeoutSeconds: ref
            .read(settingsProvider)
            .keepAliveTimeoutSeconds,
      );
      if (!mounted || generation != _loadGeneration) return;
      if (_backendKind == MultiplexerBackendKind.herdr) {
        // herdr: スナップショットを取得して共通 domain に変換する。
        final snapshot = await _operations.fetchHerdrSnapshot(client);
        if (!mounted || generation != _loadGeneration) return;
        setState(() {
          _herdrSnapshot = snapshot;
          _isLoadingSessions = false;
        });
        // アクティブセッションへも共通 domain 経由で登録する。
        ref
            .read(activeSessionsProvider.notifier)
            .updateSessionsFromDomain(
              connectionId: widget.connection.id,
              connectionName: widget.connection.name,
              host: widget.connection.host,
              sessions: snapshot.toDomainSessions(),
              backend: MultiplexerBackendKind.herdr,
            );
      } else {
        await _reloadSessions(client, generation);
      }
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoadingSessions = false;
        _sessionError = _sessionErrorText(e);
      });
    } finally {
      await client?.disconnect();
    }
  }

  /// 接続済みクライアントでセッション一覧を取得し、状態とproviderへ反映する。
  Future<void> _reloadSessions(SshClient client, int generation) async {
    final sessions = await _operations.fetchTmuxSessions(client);
    if (!mounted || generation != _loadGeneration) return;
    setState(() {
      _sessions = sessions;
      _isLoadingSessions = false;
    });
    ref
        .read(activeSessionsProvider.notifier)
        .updateSessionsFromDomain(
          connectionId: widget.connection.id,
          connectionName: widget.connection.name,
          host: widget.connection.host,
          sessions: sessions.map((s) => s.toDomain()).toList(),
          backend: MultiplexerBackendKind.tmux,
        );
  }

  /// セッション / workspace を kill する（確認ダイアログ付き）。
  ///
  /// tmux: `kill-session` / herdr: `workspace close`（連鎖 close の警告）。
  /// kill と一覧再取得を同一接続で行い、SSH往復を1回に抑える。
  Future<void> _killSession(MultiplexerSession session) async {
    if (_backendKind == MultiplexerBackendKind.herdr) {
      await _killHerdrWorkspace(session);
      return;
    }

    final sessionName = session.name;
    final confirmed = await showMuxConfirm(
      context,
      title: context.l10n.connKillSessionTitle,
      message: context.l10n.connKillSessionMessage(sessionName),
      confirmLabel: context.l10n.connKill,
      cancelLabel: context.l10n.connCancel,
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    final generation = ++_loadGeneration;
    setState(() {
      _isLoadingSessions = true;
      _sessionError = null;
    });

    SshClient? client;
    try {
      client = await _operations.connect(
        connection: widget.connection,
        factory: widget.sshClientFactory,
        l10n: context.l10n,
        // 経路②の keepalive 上書き値（接続個別 > 全体設定・🤝3）。
        globalKeepAliveTimeoutSeconds: ref
            .read(settingsProvider)
            .keepAliveTimeoutSeconds,
      );
      if (!mounted || generation != _loadGeneration) return;
      // 同一接続でそのまま一覧を再取得（kill → reload の await 順序を維持）
      final sessions = await _operations.killSessionAndReload(
        client,
        sessionName,
      );
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _sessions = sessions;
        _isLoadingSessions = false;
      });
      ref
          .read(activeSessionsProvider.notifier)
          .updateSessionsFromDomain(
            connectionId: widget.connection.id,
            connectionName: widget.connection.name,
            host: widget.connection.host,
            sessions: sessions.map((s) => s.toDomain()).toList(),
            backend: MultiplexerBackendKind.tmux,
          );
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.connSessionKilled(sessionName),
          tone: MuxTone.ok,
        );
      }
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoadingSessions = false;
        _sessionError = _sessionErrorText(e);
      });
    } finally {
      await client?.disconnect();
    }
  }

  /// herdr workspace を閉じる（Q-05: `herdr workspace close`）。
  ///
  /// workspace 内の全 tab / pane が連鎖終了するため、確認ダイアログで
  /// 明示した上で実行する（R2: 連鎖 close の破壊）。閉鎖後の一覧は
  /// スナップショット再取得で同期する。
  Future<void> _killHerdrWorkspace(MultiplexerSession workspace) async {
    final workspaceId = workspace.id;
    if (workspaceId == null || workspaceId.isEmpty) {
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.connCannotCloseWorkspace,
          tone: MuxTone.bad,
        );
      }
      return;
    }

    final confirmed = await showMuxConfirm(
      context,
      title: context.l10n.connCloseWorkspaceTitle,
      message: context.l10n.connCloseWorkspaceMessage(workspace.name),
      confirmLabel: context.l10n.connClose,
      cancelLabel: context.l10n.connCancel,
      destructive: true,
    );

    if (!confirmed || !mounted) return;

    final generation = ++_loadGeneration;
    setState(() {
      _isLoadingSessions = true;
      _sessionError = null;
    });

    SshClient? client;
    try {
      client = await _operations.connect(
        connection: widget.connection,
        factory: widget.sshClientFactory,
        l10n: context.l10n,
        // 経路②の keepalive 上書き値（接続個別 > 全体設定・🤝3）。
        globalKeepAliveTimeoutSeconds: ref
            .read(settingsProvider)
            .keepAliveTimeoutSeconds,
      );
      if (!mounted || generation != _loadGeneration) return;
      final snapshot = await _operations.closeWorkspace(client, workspaceId);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _herdrSnapshot = snapshot;
        _isLoadingSessions = false;
      });
      ref
          .read(activeSessionsProvider.notifier)
          .updateSessionsFromDomain(
            connectionId: widget.connection.id,
            connectionName: widget.connection.name,
            host: widget.connection.host,
            sessions: snapshot.toDomainSessions(),
            backend: MultiplexerBackendKind.herdr,
          );
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.connWorkspaceClosed(workspace.name),
          tone: MuxTone.ok,
        );
      }
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoadingSessions = false;
        _sessionError = _sessionErrorText(e);
      });
    } finally {
      await client?.disconnect();
    }
  }

  Widget _buildExpandedContent(List<ActiveSession> activeSessions) {
    // Tmux/Herdr を共通 domain モデル（MultiplexerSession）で表示する。
    // T16（Q-05）: herdr も workspace 操作（New/Kill）を有効化する。
    final sessions = _backendKind == MultiplexerBackendKind.herdr
        ? (_herdrSnapshot?.toDomainSessions() ?? const <MultiplexerSession>[])
        : _sessions.map((s) => s.toDomain()).toList();

    // tmux / herdr とも provider の最新ウィンドウ数を優先（ターミナルでの
    // ウィンドウ作成/削除後もカウンタが追従するようにする）。
    // キーは sessionId ?? sessionName（ID 優先）で、同名ラベル（herdr の
    // "tmp" w3/w4）によるカウント混線を防ぐ。
    final liveWindowCounts = {
      for (final a in activeSessions)
        a.sessionId ?? a.sessionName: a.windowCount,
    };

    return ExpandedSessionsPanel(
      sessions: sessions,
      liveWindowCounts: liveWindowCounts,
      isLoading: _isLoadingSessions,
      sessionError: _sessionError,
      backendKind: _backendKind,
      onReload: _fetchSessions,
      onNewSession: _showNewSessionDialog,
      onEdit: widget.onEdit,
      onDelete: widget.onDelete,
      onSessionTap: (sessionName, sessionId) =>
          widget.onConnect(sessionName, sessionId: sessionId),
      onKill: _killSession,
    );
  }

  Future<void> _showNewSessionDialog() async {
    // tmux: セッション名 / herdr: workspace 名。既存名で重複チェックする。
    final existingSessionNames = _backendKind == MultiplexerBackendKind.herdr
        ? (_herdrSnapshot?.toDomainSessions() ?? const <MultiplexerSession>[])
              .map((s) => s.name)
              .toList()
        : _sessions.map((s) => s.name).toList();

    final sessionName = await showMuxSheet<String>(
      context,
      builder: (_, controller) =>
          NewSessionDialog(existingSessionNames: existingSessionNames),
    );

    if (sessionName == null || sessionName.isEmpty) return;
    if (_backendKind == MultiplexerBackendKind.herdr) {
      // Q-05: herdr は workspace を作成する。
      await _createHerdrWorkspace(sessionName);
    } else {
      widget.onConnect(sessionName);
    }
  }

  /// herdr workspace を作成する（Q-05: `herdr workspace create`）。
  ///
  /// 作成とスナップショット再取得を同一 SSH 接続で行い、一覧と
  /// アクティブセッションを更新する。
  Future<void> _createHerdrWorkspace(String label) async {
    final generation = ++_loadGeneration;
    setState(() {
      _isLoadingSessions = true;
      _sessionError = null;
    });

    SshClient? client;
    try {
      client = await _operations.connect(
        connection: widget.connection,
        factory: widget.sshClientFactory,
        l10n: context.l10n,
        // 経路②の keepalive 上書き値（接続個別 > 全体設定・🤝3）。
        globalKeepAliveTimeoutSeconds: ref
            .read(settingsProvider)
            .keepAliveTimeoutSeconds,
      );
      if (!mounted || generation != _loadGeneration) return;
      final snapshot = await _operations.createWorkspace(client, label);
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _herdrSnapshot = snapshot;
        _isLoadingSessions = false;
      });
      ref
          .read(activeSessionsProvider.notifier)
          .updateSessionsFromDomain(
            connectionId: widget.connection.id,
            connectionName: widget.connection.name,
            host: widget.connection.host,
            sessions: snapshot.toDomainSessions(),
            backend: MultiplexerBackendKind.herdr,
          );
      if (mounted) {
        showMuxToast(
          context,
          message: context.l10n.connWorkspaceCreated(label),
          tone: MuxTone.ok,
        );
      }
    } catch (e) {
      if (!mounted || generation != _loadGeneration) return;
      setState(() {
        _isLoadingSessions = false;
        _sessionError = _sessionErrorText(e);
      });
    } finally {
      await client?.disconnect();
    }
  }
}
