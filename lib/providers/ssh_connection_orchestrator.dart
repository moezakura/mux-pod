import 'dart:async';

import '../../l10n/app_localizations.dart';
import '../../l10n/l10n_lookup.dart';
import '../../services/ssh/ssh_client.dart';
import 'connection_provider.dart';
import 'ssh_state.dart';

/// SSH 接続のオーケストレーション（協調オブジェクト）
///
/// `ssh_provider.dart`（[SshNotifier]）からのみ生成・保有される。
/// SSH クライアントの生成・破棄・保有、接続状態ストリーム購読と切断検知、
/// write / resize / checkConnection を担う。再接続の必須内部状態
/// （`_lastConnection` / `_lastOptions`）の保有者でもある。
///
/// 再接続ポリシー（[SshReconnectPolicy]）とはクロージャ注入のみで結合し、
/// クラス参照を持たない（非循環）。状態の読み書きはすべて注入された
/// `getState` / `updateState` 経由で行う。
class SshConnectionOrchestrator {
  final SshState Function() _getState;
  final void Function(SshState Function(SshState)) _updateState;
  final Future<bool> Function() _requestReconnect;
  final bool Function() _shouldScheduleNextAttempt;
  final void Function(String connectionId) _onLastConnected;
  final Future<void> Function(
    String connectionName,
    String host,
    AppLocalizations l10n,
  )
  _startForeground;
  final Future<void> Function() _stopForeground;

  /// SshClient 生成の注入（テスト用・未注入時は実物）。
  final SshClient Function() _clientFactory;

  SshClient? _client;
  Connection? _clientConnection;
  Connection? get activeConnection =>
      _client == null ? null : _clientConnection;
  bool _maintenanceEnabled = true;
  int _connectionGeneration = 0;
  Future<void> _foregroundOperations = Future<void>.value();
  final Expando<Future<void>> _clientDisposals = Expando<Future<void>>();
  void setMaintenanceEnabled(bool enabled) {
    _maintenanceEnabled = enabled;
    _client?.setMaintenanceEnabled(enabled);
  }

  // 再接続用のキャッシュ
  Connection? _lastConnection;
  SshConnectOptions? _lastOptions;

  // 接続状態監視用
  StreamSubscription<SshConnectionState>? _connectionStateSubscription;

  // 再接続の single-flight（Codex B3）: timer callback と reconnectNow の同時
  // 実行を防ぎ、進行中の結果を共有する。
  bool _reconnectInFlight = false;
  int _reconnectInFlightGeneration = -1;
  Completer<bool>? _reconnectInFlightResult;

  /// 切断検知コールバック（外部から設定可能・ハンドラの単一所有者）
  void Function()? onDisconnectDetected;

  /// 再接続成功コールバック（外部から設定可能・ハンドラの単一所有者）
  void Function()? onReconnectSuccess;

  SshConnectionOrchestrator({
    required SshState Function() getState,
    required void Function(SshState Function(SshState)) updateState,
    required Future<bool> Function() requestReconnect,
    required bool Function() shouldScheduleNextAttempt,
    required void Function(String connectionId) onLastConnected,
    required Future<void> Function(
      String connectionName,
      String host,
      AppLocalizations l10n,
    )
    startForeground,
    required Future<void> Function() stopForeground,
    SshClient Function()? clientFactory,
  }) : _getState = getState,
       _updateState = updateState,
       _requestReconnect = requestReconnect,
       _shouldScheduleNextAttempt = shouldScheduleNextAttempt,
       _onLastConnected = onLastConnected,
       _startForeground = startForeground,
       _stopForeground = stopForeground,
       // テスト用注入（未注入時は実物。実装計画 §L4 テスト10: 再接続時に
       // fake SshClient が受ける options の振る舞いで検証するための注入点）。
       _clientFactory = clientFactory ?? SshClient.new;

  /// 設定言語から解決したローカライズ文字列。
  AppLocalizations get _l10n => lookupL10n();

  /// SSHクライアントを取得
  SshClient? get client => _client;

  /// 最後の接続情報
  Connection? get lastConnection => _lastConnection;

  /// 最後の接続オプション
  SshConnectOptions? get lastOptions => _lastOptions;

  /// 再接続可能な接続情報がキャッシュ済みか
  bool get hasCachedConnection =>
      _lastConnection != null && _lastOptions != null;

  /// SSH接続を確立（シェル付き - 従来方式）
  Future<void> connect(Connection connection, SshConnectOptions options) async {
    final generation = ++_connectionGeneration;
    _updateState(
      (s) => s.copyWith(
        connectionState: SshConnectionState.connecting,
        error: null,
      ),
    );
    if (!_isCurrent(generation)) return;

    final previousSubscription = _connectionStateSubscription;
    if (previousSubscription != null) {
      _connectionStateSubscription = null;
      await previousSubscription.cancel();
      if (!_isCurrent(generation)) return;
    }

    await _establishConnection(
      generation: generation,
      connection: connection,
      options: options,
      launchShell: true,
    );
  }

  /// SSH接続を確立（シェルなし - tmuxコマンド方式用）
  ///
  /// exec()のみ使用するため、シェルは起動しない。
  Future<void> connectWithoutShell(
    Connection connection,
    SshConnectOptions options,
  ) async {
    final generation = ++_connectionGeneration;
    // 再接続用にキャッシュ
    _lastConnection = connection;
    _lastOptions = options;

    // 既存の接続状態監視をキャンセル
    final previousSubscription = _connectionStateSubscription;
    _connectionStateSubscription = null;
    if (previousSubscription != null) {
      await previousSubscription.cancel();
      if (!_isCurrent(generation)) return;
    }

    _updateState(
      (s) => s.copyWith(
        connectionState: SshConnectionState.connecting,
        error: null,
        isReconnecting: false,
        reconnectAttempt: 0,
      ),
    );
    if (!_isCurrent(generation)) return;

    await _establishConnection(
      generation: generation,
      connection: connection,
      options: options,
      launchShell: false,
    );
  }

  Future<void> _establishConnection({
    required int generation,
    required Connection connection,
    required SshConnectOptions options,
    required bool launchShell,
  }) async {
    if (!_isCurrent(generation)) return;
    final previousClient = _client;
    if (previousClient != null) {
      _client = null;
      unawaited(_queueForegroundStop());
      await _disposeClientOnce(previousClient);
      if (!_isCurrent(generation)) return;
    }
    final client = _clientFactory()..setMaintenanceEnabled(_maintenanceEnabled);
    _client = client;
    _clientConnection = connection;
    final subscription = launchShell
        ? null
        : client.connectionStateStream.listen((newState) {
            if (!_isCurrent(generation) || !identical(_client, client)) return;
            _onConnectionStateChanged(newState);
          });
    if (subscription != null) {
      _connectionStateSubscription = subscription;
    }

    try {
      await _connectClient(client, connection, options);
      if (!_isCurrent(generation)) {
        await _cleanupClient(client, subscription);
        return;
      }

      if (launchShell) {
        await client.startShell();
        if (!_isCurrent(generation)) {
          await _cleanupClient(client, subscription);
          return;
        }
      }

      _updateState(
        (s) => launchShell
            ? s.copyWith(connectionState: SshConnectionState.connected)
            : s.copyWith(
                connectionState: SshConnectionState.connected,
                isReconnecting: false,
                reconnectAttempt: 0,
              ),
      );
      if (!_isCurrent(generation)) {
        await _cleanupClient(client, subscription);
        return;
      }

      // 最終接続日時を更新
      _onLastConnected(connection.id);
      if (!_isCurrent(generation)) {
        await _cleanupClient(client, subscription);
        return;
      }

      // Foreground Serviceを開始してバックグラウンドでも接続を維持
      await _queueForegroundStart(generation, connection);
      if (!_isCurrent(generation)) {
        await _cleanupClient(client, subscription);
        return;
      }
    } catch (e) {
      if (!_isCurrent(generation)) {
        await _cleanupClient(client, subscription);
        return;
      }
      _updateState(
        (s) => s.copyWith(
          connectionState: SshConnectionState.error,
          error: e.toString(),
        ),
      );
      await _cleanupClient(client, subscription);
    }
  }

  bool _isCurrent(int generation) => generation == _connectionGeneration;

  Future<void> _queueForegroundStart(int generation, Connection connection) =>
      _enqueueForegroundOperation(() async {
        if (!_isCurrent(generation)) return;
        try {
          await _startForeground(connection.name, connection.host, _l10n);
        } catch (e, stackTrace) {
          try {
            await _stopForeground();
          } catch (_) {}
          Error.throwWithStackTrace(e, stackTrace);
        }
      });

  Future<void> _queueForegroundStop() =>
      _enqueueForegroundOperation(_stopForeground);

  Future<void> _enqueueForegroundOperation(Future<void> Function() operation) {
    final result = Completer<void>();
    _foregroundOperations = _foregroundOperations.then((_) async {
      try {
        await operation();
        result.complete();
      } catch (e, stackTrace) {
        result.completeError(e, stackTrace);
      }
    });
    final future = result.future;
    unawaited(future.catchError((_) {}));
    return future;
  }

  Future<void> _cleanupClient(
    SshClient client,
    StreamSubscription<SshConnectionState>? subscription,
  ) async {
    if (subscription != null) {
      if (identical(_connectionStateSubscription, subscription)) {
        _connectionStateSubscription = null;
      }
      await subscription.cancel();
    }
    if (identical(_client, client)) {
      _client = null;
    }
    await _disposeClientOnce(client);
  }

  Future<void> _disposeClientOnce(SshClient client) {
    final existing = _clientDisposals[client];
    if (existing != null) return existing;
    final disposal = client.dispose().catchError((Object _) {});
    _clientDisposals[client] = disposal;
    return disposal;
  }

  /// 接続状態変化のハンドラ
  ///
  /// Keep-aliveやソケットからの切断検知を即座に処理する。
  void _onConnectionStateChanged(SshConnectionState newState) {
    // 接続中の状態から切断/エラーになった場合
    if (_getState().isConnected &&
        (newState == SshConnectionState.error ||
            newState == SshConnectionState.disconnected)) {
      // 状態を更新
      _updateState(
        (s) => s.copyWith(
          connectionState: newState,
          error: newState == SshConnectionState.error
              ? (_client?.lastError ?? _l10n.sshConnectionLost)
              : null,
        ),
      );

      // 切断検知コールバックを呼び出し
      onDisconnectDetected?.call();

      // 自動再接続を試みる（すでに再接続中でなければ）
      if (!_getState().isReconnecting) {
        _requestReconnect();
      }
    }
  }

  /// 実際の再接続処理
  ///
  /// **single-flight（Codex B3）**: timer callback（[reconnect]）と
  /// [reconnectNow] の両方から同時に呼ばれ得るため、実行中は重複実行せず
  /// 進行中の結果を共有する（古い完了結果による state 上書きも発生しない）。
  ///
  /// [force] はユーザー操作の即時再接続用。進行中の接続試行（無応答な
  /// handshake 等）を世代ごと切り離し、古い試行が完了しても状態を上書き
  /// させずに新しい接続試行を開始する。
  Future<bool> reconnectConnection({bool force = false}) async {
    if (force && _reconnectInFlight) {
      _connectionGeneration++;
      _reconnectInFlight = false;
      _reconnectInFlightResult = null;
      _reconnectInFlightGeneration = -1;
    }
    while (_reconnectInFlight) {
      final inFlight = _reconnectInFlightResult;
      if (inFlight == null) break;
      if (_reconnectInFlightGeneration == _connectionGeneration) {
        return inFlight.future;
      }
      try {
        await inFlight.future;
      } catch (_) {}
    }
    _reconnectInFlight = true;
    final completer = Completer<bool>();
    _reconnectInFlightResult = completer;
    final generation = _connectionGeneration;
    _reconnectInFlightGeneration = generation;
    final connection = _lastConnection;
    final options = _lastOptions;
    SshClient? client;
    try {
      if (connection == null || options == null) {
        _updateState((s) => s.copyWith(isReconnecting: false));
        _completeOnce(completer, false);
        return false;
      }

      // ネットワークがオフラインの場合は中断
      if (!_getState().isNetworkAvailable) {
        _updateState((s) => s.copyWith(isPaused: true, isReconnecting: true));
        _completeOnce(completer, false);
        return false;
      }

      // Mark reconnect in flight before the first await so resumed polling
      // (SessionPollEngine) cannot schedule a competing reconnect timer.
      _updateState((s) => s.copyWith(isReconnecting: true, isPaused: false));

      // 既存の接続状態監視をキャンセル
      await _connectionStateSubscription?.cancel();
      _connectionStateSubscription = null;
      if (generation != _connectionGeneration) {
        _completeOnce(completer, false);
        return false;
      }

      // 古いクライアントをクリーンアップ（await: 旧 managed PTY / TUI が
      // 閉じる前に新クライアントで起動しないことを保証・Codex B3）。
      // 既に閉じた transport の dispose が失敗しても再接続は継続する。
      final previous = _client;
      _client = null;
      if (previous != null) {
        await _disposeClientOnce(previous);
      }
      if (generation != _connectionGeneration) {
        _completeOnce(completer, false);
        return false;
      }

      client = _clientFactory()..setMaintenanceEnabled(_maintenanceEnabled);
      _client = client;
      _clientConnection = connection;

      // 接続状態のストリームを監視（切断検知の高速化）
      _connectionStateSubscription = client.connectionStateStream.listen((
        newState,
      ) {
        if (generation != _connectionGeneration ||
            !identical(_client, client)) {
          return;
        }
        _onConnectionStateChanged(newState);
      });

      await _connectClient(client, connection, options);
      if (generation != _connectionGeneration) {
        if (identical(_client, client)) {
          _client = null;
          await _connectionStateSubscription?.cancel();
          _connectionStateSubscription = null;
        }
        await _disposeClientOnce(client);
        _completeOnce(completer, false);
        return false;
      }

      _updateState(
        (s) => s.copyWith(
          connectionState: SshConnectionState.connected,
          isReconnecting: false,
          isPaused: false,
          reconnectAttempt: 0,
          error: null,
          nextRetryAt: null,
        ),
      );

      // 再接続成功コールバック
      onReconnectSuccess?.call();

      _completeOnce(completer, true);
      return true;
    } catch (e) {
      if (generation != _connectionGeneration) {
        if (client != null && identical(_client, client)) {
          _client = null;
          await _connectionStateSubscription?.cancel();
          _connectionStateSubscription = null;
        }
        if (client != null) {
          await _disposeClientOnce(client);
        }
        _completeOnce(completer, false);
        return false;
      }
      if (client != null) {
        await _cleanupClient(client, _connectionStateSubscription);
        _connectionStateSubscription = null;
      }
      // 再接続失敗、次の試行をスケジュール
      final shouldSchedule = _shouldScheduleNextAttempt();
      _updateState(
        (s) => s.copyWith(
          connectionState: SshConnectionState.error,
          error: _l10n.sshReconnectFailed(e.toString()),
          isReconnecting: shouldSchedule,
        ),
      );

      // 自動で次の試行をスケジュール（無制限リトライの場合）
      if (shouldSchedule) {
        // 非同期で次の再接続をスケジュール
        Future.microtask(() => _requestReconnect());
      }

      _completeOnce(completer, false);
      return false;
    } finally {
      if (identical(_reconnectInFlightResult, completer)) {
        _reconnectInFlight = false;
        _reconnectInFlightResult = null;
        _reconnectInFlightGeneration = -1;
      }
    }
  }

  /// 完了済み completer への二重完了を防ぐ。
  void _completeOnce(Completer<bool> completer, bool value) {
    if (!completer.isCompleted) completer.complete(value);
  }

  /// クライアント接続に `options.timeout` の上限を設ける。
  ///
  /// TCP 接続後に対向が SSH バナー/認証を返さない場合でも、無期限に
  /// reconnect の single-flight を占有しないようにする。
  Future<void> _connectClient(
    SshClient client,
    Connection connection,
    SshConnectOptions options,
  ) {
    final future = client.connect(
      host: connection.host,
      port: connection.port,
      username: connection.username,
      options: options,
      l10n: _l10n,
    );
    final timeoutSeconds = options.timeout;
    if (timeoutSeconds <= 0) return future;
    return future.timeout(
      Duration(seconds: timeoutSeconds),
      onTimeout: () => throw TimeoutException(
        'SSH connection timed out after ${timeoutSeconds}s',
      ),
    );
  }

  /// 接続がアクティブかチェック
  bool checkConnection() {
    return _client != null && _client!.isConnected;
  }

  /// 切断（接続状態監視のキャンセル以降）
  Future<void> disconnect() async {
    final generation = ++_connectionGeneration;
    _lastConnection = null;
    _lastOptions = null;
    final client = _client;
    _client = null;

    // Foreground Serviceを停止
    final stopForeground = _queueForegroundStop();

    // 接続状態監視をキャンセル
    final subscription = _connectionStateSubscription;
    _connectionStateSubscription = null;
    await subscription?.cancel();
    if (generation != _connectionGeneration) {
      await client?.disconnect();
      await stopForeground;
      return;
    }

    await stopForeground;
    if (generation != _connectionGeneration) {
      await client?.disconnect();
      return;
    }

    await client?.disconnect();
    if (generation != _connectionGeneration) return;
    _updateState(
      (s) => s.copyWith(
        connectionState: SshConnectionState.disconnected,
        error: null,
        sessionTitle: null,
        isReconnecting: false,
        isPaused: false,
        reconnectAttempt: 0,
        nextRetryAt: null,
      ),
    );
  }

  /// データを送信
  void write(String data) {
    _client?.write(data);
  }

  /// ターミナルサイズを変更
  void resize(int cols, int rows) {
    _client?.resize(cols, rows);
  }

  /// onDispose 用クリーンアップ（接続状態監視・クライアント）
  void dispose() {
    _connectionGeneration++;
    _lastConnection = null;
    _lastOptions = null;
    _connectionStateSubscription?.cancel();
    _connectionStateSubscription = null;
    final client = _client;
    _client = null;
    if (client != null) {
      unawaited(_disposeClientOnce(client));
    }
    unawaited(_queueForegroundStop());
  }
}
