import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/providers/ssh_provider.dart';
import 'package:flutter_muxpod/screens/terminal/terminal_screen.dart';
import 'package:flutter_muxpod/services/ssh/ssh_client.dart';
import 'package:flutter_muxpod/theme/mux_tokens.dart';

import '../../helpers/fake_ssh_client.dart';
import '../../helpers/fake_ssh_notifier.dart';
import '../../helpers/terminal_parity_pump.dart';
import '../../helpers/terminal_test_scaffold.dart';

/// 初回 SSH 接続だけ失敗し、Retry 後の再セットアップで成功する notifier。
class _FailInitialConnectNotifier extends FakeSshNotifier {
  _FailInitialConnectNotifier(this._fixture);

  final FakeSshClient _fixture;
  bool _failFirst = true;
  int connectWithoutShellCalls = 0;

  @override
  Future<void> connectWithoutShell(
    Connection connection,
    SshConnectOptions options,
  ) async {
    connectWithoutShellCalls++;
    if (_failFirst) {
      _failFirst = false;
      client = null;
      if (ref.mounted) {
        state = state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'initial ssh failure',
        );
      }
      return;
    }
    client = _fixture;
    await super.connectWithoutShell(connection, options);
  }
}

/// 切断後の手動再接続をシミュレートする notifier（transport 成功で callback）。
class _DropRetryNotifier extends FakeSshNotifier {
  _DropRetryNotifier({super.client});

  int reconnectNowCalls = 0;

  @override
  Future<bool> reconnectNow() async {
    reconnectNowCalls++;
    if (ref.mounted) {
      state = state.copyWith(
        connectionState: SshConnectionState.connected,
        error: null,
        isReconnecting: false,
      );
    }
    onReconnectSuccess?.call();
    return true;
  }
}

/// ヘッダー直下の 2px 赤バー（状態表示専用・タップ不可）を探すファインダー。
/// `Container(height: 2, color: ...)` はコンストラクタ内で
/// `constraints == BoxConstraints.tightFor(height: 2)` に統合される。
Finder _disconnectBarFinder() {
  return find.byWidgetPredicate(
    (w) =>
        w is Container &&
        w.color == MuxTokens.light.bad &&
        w.constraints?.minHeight == 2 &&
        w.constraints?.maxHeight == 2,
  );
}

/// 通信エラーパネルのファインダー。
Finder _commErrorPanelFinder() {
  return find.byKey(const Key('comm_error_panel'));
}

void main() {
  group('TerminalScreen disconnect UI (Issue #118)', () {
    testWidgets(
      'disconnected state shows termDisconnected, Retry and red bar',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        // 切断状態へ遷移（isReconnecting = false / isConnected = false）
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.disconnected,
          isReconnecting: false,
        );
        await tester.pump();

        // 右上インジケーター: termDisconnected + 再試行ボタン
        expect(find.text('Disconnected'), findsOneWidget);
        expect(find.text('Retry'), findsOneWidget);

        // ヘッダー直下の赤バー（height 2）
        expect(_disconnectBarFinder(), findsOneWidget);
      },
    );

    testWidgets(
      'provider error transition shows one comm error panel and suppresses '
      'repeats',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        // 初回エラー遷移（接続中 → エラー、再接続ループ相当）でパネル 1 回表示
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: first',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);
        expect(find.text('Connection to the server was lost.'), findsNothing);
        expect(find.text('Connection lost'), findsOneWidget);
        // アクション文言は termReconnectNow（'Reconnect now'）
        expect(find.text('Reconnect now'), findsOneWidget);

        // 折りたたみ時は例外詳細（detail）は非表示
        expect(find.text('Reconnect failed: first'), findsNothing);

        // 展開トグル（▾）をタップ → 例外詳細（detail）を表示
        await tester.tap(find.byIcon(Icons.expand_more));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(
          find.textContaining('Reconnect failed: first', findRichText: true),
          findsOneWidget,
        );
        expect(
          find.textContaining(
            'Connection to the server was lost.',
            findRichText: true,
          ),
          findsOneWidget,
        );

        // 同一 error の再遷移（値が同一）は遷移条件により再表示されない
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: first',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);

        // 再失敗は表示中の詳細を更新し、パネルを積まない。
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: second',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);
        expect(
          find.textContaining('Reconnect failed: second', findRichText: true),
          findsOneWidget,
        );
        await tester.tap(find.byIcon(Icons.expand_less));
        await tester.pump();
        expect(find.byType(SelectableText), findsNothing);
        expect(find.byIcon(Icons.expand_more), findsOneWidget);
      },
    );

    testWidgets(
      'continuous failure does not re-show panel after the error-null cycle '
      '(reviewer R1-1)',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        // 再接続ループ 1 サイクル目: 失敗（error 設定）→ パネル 1 回
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: boom',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);
        expect(find.textContaining('Reconnect failed: boom'), findsNothing);

        // reconnect() 相当: isReconnecting のまま error のみ null クリア
        // （SshState.copyWith は error を無条件に書き込むため error が消える）
        notifier.state = notifier.state.copyWith(
          error: null,
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);

        // 同一文言で再失敗（次のバックオフサイクル）→ 再表示されない
        // （抑止状態は真の復帰時のみリセットされる）
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: boom',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);

        // 真の復帰（isConnected）で抑止状態がリセットされ、表示中の
        // パネルも自動で閉じる（退場アニメーション分の時間を進める）。
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.connected,
          error: null,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(_commErrorPanelFinder(), findsNothing);

        // 復帰後の別切断では再度 1 回だけ通知される。旧実装（error == null で
        // リセット）では同一文言にレート制限が残り再通知されないため、
        // この検証で固定版と識別できる。
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: boom',
          isReconnecting: true,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);
        // detail は折りたたまれているため本文のみ表示される
        expect(find.textContaining('Reconnect failed: boom'), findsNothing);
        expect(find.text('Reconnect now'), findsOneWidget);
      },
    );

    testWidgets(
      'initial connection failure shows only the existing comm error panel '
      '(reviewer R1-2)',
      (tester) async {
        // 存在しない接続 ID で初期接続を失敗させる（実コードの
        // _connectAndSetup → _showErrorSnackBar 経路）。
        await TerminalTestScaffold.pumpTerminalScreen(
          tester,
          connectionId: 'no-such-conn',
        );

        // 既存エラーパネルの 1 件のみ（アクションは「今すぐ再接続」に統一）
        expect(find.byKey(const Key('comm_error_panel')), findsOneWidget);
        expect(find.text('Reconnect now'), findsOneWidget);

        // provider 側の初期接続失敗状態遷移（connecting → error、
        // （以前はここに追加の Toast 表示条件があった）
        final notifier =
            ProviderScope.containerOf(
                  tester.element(find.byType(TerminalScreen)),
                ).read(sshProvider.notifier)
                as FakeSshNotifier;

        // インジケーターの Retry（reconnectNow）相当: previous が hasError のまま
        // 再失敗 → 今回の追加条件（previous.hasError）で Toast が 1 回表示される
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: B',
          isReconnecting: false,
        );
        await tester.pump();
        expect(_commErrorPanelFinder(), findsOneWidget);
        // detail は折りたたまれているため例外文言は非表示
        expect(find.textContaining('Reconnect failed: B'), findsNothing);
        expect(find.text('Reconnect now'), findsOneWidget);
      },
    );

    testWidgets(
      'Retry after initial SSH failure reruns setup and restores the terminal',
      (tester) async {
        late _FailInitialConnectNotifier notifier;
        final client = await TerminalParityPump.pumpTerminalScreen(
          tester,
          sshNotifierFactory: (fixture) {
            notifier = _FailInitialConnectNotifier(fixture);
            return notifier;
          },
        );

        expect(notifier.state.hasError, isTrue);
        expect(notifier.connectWithoutShellCalls, 1);
        expect(find.text('Retry'), findsOneWidget);

        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(notifier.connectWithoutShellCalls, 2);
        expect(notifier.state.isConnected, isTrue);
        expect(find.text('Retry'), findsNothing);
        expect(
          client.execCommands.any((c) => c.contains('list-panes -a')),
          isTrue,
          reason: 'Retry must rerun terminal setup (tmux tree refresh)',
        );
        expect(find.text('mysession'), findsOneWidget);
      },
    );

    testWidgets(
      'Retry after disconnect reconnects and resumes terminal polling',
      (tester) async {
        late _DropRetryNotifier notifier;
        final client = await TerminalParityPump.pumpTerminalScreen(
          tester,
          sshNotifierFactory: (fixture) {
            notifier = _DropRetryNotifier(client: fixture);
            return notifier;
          },
        );
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.disconnected,
          isReconnecting: false,
        );
        await tester.pump();
        client.execCommands.clear();

        await tester.tap(find.text('Retry'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        expect(notifier.reconnectNowCalls, 1);
        expect(notifier.state.isConnected, isTrue);
        expect(find.text('Retry'), findsNothing);
        expect(
          client.execCommands.any((c) => c.contains('capture-pane')),
          isTrue,
          reason: 'Reconnect success must restart pane polling',
        );
      },
    );

    testWidgets('connected state hides the red bar', (tester) async {
      await TerminalTestScaffold.pumpTerminalScreen(tester);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(TerminalScreen)),
      );
      final notifier = container.read(sshProvider.notifier) as FakeSshNotifier;

      // 接続中（isConnected）は赤バーが表示されない
      expect(_disconnectBarFinder(), findsNothing);

      // 切断すると表示され、接続復帰で消える
      notifier.state = notifier.state.copyWith(
        connectionState: SshConnectionState.disconnected,
      );
      await tester.pump();
      expect(_disconnectBarFinder(), findsOneWidget);

      notifier.state = notifier.state.copyWith(
        connectionState: SshConnectionState.connected,
        error: null,
      );
      await tester.pump();
      expect(_disconnectBarFinder(), findsNothing);
    });

    testWidgets(
      'reconnect countdown shows compact Ns (C) and updates every second',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        // 自動再接続の待機中（nextRetryAt が未来）: カウントダウン形式で表示し、
        // 「Reconnecting」の文字は出ない（接続処理中のみ出る）。
        notifier.state = notifier.state.copyWith(
          isReconnecting: true,
          reconnectAttempt: 3,
          nextRetryAt: DateTime.now().add(const Duration(seconds: 5)),
        );
        await tester.pump();
        expect(find.text('5s (3)'), findsOneWidget);
        // インジケーター側には「Reconnecting」表示は出ない（接続処理中のみ）
        expect(find.text('Reconnecting (3)'), findsNothing);

        // 1 秒経過でカウントダウンが減る（state 遷移なしで毎秒更新）
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('4s (3)'), findsOneWidget);

        // 待機終了 → 接続処理中の表示に戻る（カウンタが 0 になったら非表示）
        await tester.pump(const Duration(seconds: 5));
        expect(find.text('Reconnecting (3)'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping the reconnecting indicator toggles the reconnect panel',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        notifier.state = notifier.state.copyWith(
          isReconnecting: true,
          reconnectAttempt: 2,
          nextRetryAt: DateTime.now().add(const Duration(seconds: 5)),
        );
        await tester.pump();

        // 待機中インジケーターをタップ → 詳細パネル（カウントダウン + 試行回数）表示
        await tester.tap(find.text('5s (2)'));
        await tester.pump();
        expect(find.text('Reconnecting'), findsOneWidget);
        expect(find.text('Next reconnect'), findsOneWidget);
        expect(find.text('5s'), findsOneWidget);
        expect(find.text('Reconnect attempts'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(
          find.text(
            'Will retry automatically until the connection is restored',
          ),
          findsOneWidget,
        );

        final panel = find.text('Next reconnect');
        final indicator = find.text('5s (2)');
        expect(
          tester.getTopLeft(panel).dy,
          greaterThan(tester.getBottomLeft(indicator).dy),
        );
        // ターミナルの背後に隠れている場合、ヒットテストはパネルに届かない。
        expect(panel.hitTestable(), findsOneWidget);
        await tester.pump(const Duration(seconds: 1));
        expect(find.text('4s'), findsOneWidget);

        // パネルは開いたまま 10 秒で自動的に閉じる
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text('Reconnecting'), findsNothing);
        expect(find.text('Next reconnect'), findsNothing);
      },
    );

    testWidgets('error panel fades and slides up, then slides down on close', (
      tester,
    ) async {
      await TerminalTestScaffold.pumpTerminalScreen(tester);
      final notifier =
          ProviderScope.containerOf(
                tester.element(find.byType(TerminalScreen)),
              ).read(sshProvider.notifier)
              as FakeSshNotifier;
      notifier.state = notifier.state.copyWith(
        connectionState: SshConnectionState.error,
        error: 'SocketException: test failure',
        isReconnecting: true,
      );
      await tester.pump();
      final panel = _commErrorPanelFinder();
      final fade = find
          .ancestor(of: panel, matching: find.byType(FadeTransition))
          .first;
      double opacity() => tester.widget<FadeTransition>(fade).opacity.value;
      final startingY = tester.getTopLeft(panel).dy;
      expect(opacity(), 0);
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(panel).dy, lessThan(startingY));
      await tester.pump(const Duration(milliseconds: 200));
      final settledY = tester.getTopLeft(panel).dy;
      expect(opacity(), 1);
      await tester.tap(
        find.descendant(of: panel, matching: find.byIcon(Icons.close)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(panel, findsOneWidget);
      expect(tester.getTopLeft(panel).dy, greaterThan(settledY));
      await tester.pump(const Duration(milliseconds: 200));
      expect(panel, findsNothing);
    });

    testWidgets('reconnect tooltip fades in and out without sliding', (
      tester,
    ) async {
      await TerminalTestScaffold.pumpTerminalScreen(tester);
      final notifier =
          ProviderScope.containerOf(
                tester.element(find.byType(TerminalScreen)),
              ).read(sshProvider.notifier)
              as FakeSshNotifier;
      notifier.state = notifier.state.copyWith(
        isReconnecting: true,
        reconnectAttempt: 2,
        nextRetryAt: DateTime.now().add(const Duration(seconds: 30)),
      );
      await tester.pump();
      final indicator = find.text('30s (2)');
      await tester.tap(indicator);
      await tester.pump();
      final label = find.text('Next reconnect');
      final fade = find
          .ancestor(of: label, matching: find.byType(FadeTransition))
          .first;
      double opacity() => tester.widget<FadeTransition>(fade).opacity.value;
      expect(opacity(), 0);
      final position = tester.getTopLeft(label);
      await tester.pump(const Duration(milliseconds: 100));
      expect(opacity(), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(label), position);
      await tester.pump(const Duration(milliseconds: 200));
      expect(opacity(), 1);
      await tester.tap(indicator);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(label, findsOneWidget);
      expect(opacity(), inExclusiveRange(0, 1));
      expect(tester.getTopLeft(label), position);
      await tester.pump(const Duration(milliseconds: 200));
      expect(label, findsNothing);
    });

    testWidgets(
      'comm error panel auto-closes when auto-reconnect restores connection',
      (tester) async {
        await TerminalTestScaffold.pumpTerminalScreen(tester);
        final container = ProviderScope.containerOf(
          tester.element(find.byType(TerminalScreen)),
        );
        final notifier =
            container.read(sshProvider.notifier) as FakeSshNotifier;

        // 切断検知 → 切断パネル表示
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.error,
          error: 'Reconnect failed: first',
          isReconnecting: true,
        );
        await tester.pump();
        expect(find.byKey(const Key('comm_error_panel')), findsOneWidget);

        // 自動再接続で復帰 → 表示中のパネルが自動で閉じる
        notifier.state = notifier.state.copyWith(
          connectionState: SshConnectionState.connected,
          error: null,
          isReconnecting: false,
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.byKey(const Key('comm_error_panel')), findsNothing);
      },
    );
  });
}
