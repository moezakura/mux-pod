import 'package:flutter/material.dart';

import '../../services/backend/domain/multiplexer_pane.dart';
import '../../services/backend/domain/multiplexer_session.dart';
import '../../services/backend/domain/multiplexer_window.dart';
import '../../l10n/l10n_ext.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';

/// セレクタの現在位置（H-1: ハイライト導出用）。
///
/// backend 別に、表示中の session / window / pane の現在位置を保持する。
/// tmux は provider のアクティブ状態（activeSessionName / activeWindowIndex /
/// activeWindowId / activePaneId）を渡し、herdr は表示対象 pane から導出した
/// 値を渡す。フィールドは全て nullable（未確定の段は null）。
class SelectorContext {
  /// 現在の session 名。
  final String? sessionName;

  /// 現在の session / workspace ID（tmux: "$0" / herdr: "w1"）。
  ///
  /// ハイライト判定（H-1）の一義的な基準。同名ラベル（herdr の "tmp" w3/w4）
  /// の曖昧さはこの ID で解消する。不明（旧データ等）の場合のみ名前一致へ
  /// フォールバックする。
  final String? sessionId;

  /// 現在の window インデックス。
  final int? windowIndex;

  /// 現在の window ID（tmux: "@0" / herdr: "w1:t1"）。
  final String? windowId;

  /// 現在の pane ID（tmux: "%0" / herdr: "w1:p1"）。
  final String? paneId;

  const SelectorContext({
    this.sessionName,
    this.sessionId,
    this.windowIndex,
    this.windowId,
    this.paneId,
  });
}

/// H-1: セッションのハイライト（[SelectorContext] の現在位置と照合）。
///
/// 一義的な基準は現在の session ID（[MultiplexerSession.id] ==
/// [SelectorContext.sessionId]）。現在の session ID が判明している場合は
/// ID ベース判定のみで行い、名前（表示名）一致はしない。これにより同名ラベル
/// の workspace（herdr の "tmp" w3/w4）でも、現在の workspace ID と一致する
/// ものだけがハイライトされる。
///
/// [SelectorContext.sessionId] が不明（旧データ等）の場合のみ、名前一致と
/// paneId prefix（"w1:" 等）の旧挙動へフォールバックする。
bool isCurrentSession(MultiplexerSession session, SelectorContext? current) {
  if (current == null) return false;
  // 一義的な基準: 現在の session ID と一致するか
  final currentSessionId = current.sessionId;
  final sessionId = session.id;
  if (currentSessionId != null && currentSessionId.isNotEmpty) {
    if (sessionId != null && sessionId == currentSessionId) return true;
    // paneId が現在の session に属するか（pane 由来の ID 判定）
    final paneId = current.paneId;
    if (paneId != null &&
        sessionId != null &&
        paneId.startsWith('$sessionId:')) {
      return true;
    }
    return false;
  }
  // フォールバック: sessionId が不明な場合は名前一致（旧挙動）
  if (session.name == current.sessionName) return true;
  final paneId = current.paneId;
  return sessionId != null &&
      paneId != null &&
      paneId.startsWith('$sessionId:');
}

/// H-1: ウィンドウのハイライト（[SelectorContext] の現在位置と照合）。
///
/// 一義的な基準は現在の window ID（[MultiplexerWindow.id] ==
/// [SelectorContext.windowId]）。[windowId] が判明している場合は ID 一致のみで
/// 判定し、[windowId] 不明時のみ index フォールバックする（旧挙動）。
bool isCurrentWindow(MultiplexerWindow window, SelectorContext? current) {
  if (current == null) return false;
  final currentWindowId = current.windowId;
  if (currentWindowId != null && currentWindowId.isNotEmpty) {
    return window.id == currentWindowId;
  }
  if (window.index == current.windowIndex) return true;
  return false;
}

/// H-1: ペインのハイライト（[SelectorContext] の現在位置と照合）。
bool isCurrentPane(MultiplexerPane pane, SelectorContext? current) =>
    pane.id == current?.paneId;

/// 非同期ロードされたセレクタの内容（一覧 + ヘッダー action + top）。
class SelectorContent {
  final List<Widget> children;
  final List<Widget> headerActions;

  /// 一覧の上部に表示するウィジェット（無ければ null）。
  final Widget? top;
  const SelectorContent({
    this.children = const [],
    this.headerActions = const [],
    this.top,
  });
}

/// 共通 1 段セレクタシート（選択即閉じ・元 tmux 挙動）。
///
/// 受け取った [children]（呼び出し側が構築済みのタイル）を 1 階層だけ表示する。
/// タイルの onTap は呼び出し側が「pop → コールバック」を担い、このシート自体は
/// ドリルダウン状態を持たない。3 種のシート（Select Session / Select Window /
/// Select Pane）は [title] / [icon] / [children] / [headerActions] の違いで
/// 1 クラスが表現する（M-6: タイトル統一）。
///
/// [headerActions] はヘッダー右側の mutation ボタン（tmux は能力あり（接続中）時のみ
/// 呼び出し側が構築）。[top] は一覧の上部に表示するウィジェット（tmux pane
/// シートの [PaneLayoutVisualizer]）。ハイライト（H-1）は [SelectorContext]
/// から呼び出し側がタイルへ渡す。
class MultiplexerSelectorSheet extends StatefulWidget {
  /// シートのタイトル（'Select Session' / 'Select Window' / 'Select Pane'）。
  final String title;

  /// シートのヘッダーアイコン。
  final IconData icon;

  /// 一覧に表示するタイル（呼び出し側が構築）。
  final List<Widget> children;

  /// ヘッダー右側の mutation ボタン（無ければ空）。
  final List<Widget> headerActions;

  /// 一覧の上部に表示するウィジェット（無ければ null）。
  final Widget? top;

  /// top 表示がローディング中から確定するセレクタ（herdr pane セレクタ）で
  /// maxHeight 0.7 を固定する（ローディング中の高さジャンプ防止）。
  final bool topExpected;

  /// 非同期で一覧を取得する（バグ3 根本対応: 即時 open + loading/data/error）。
  ///
  /// 戻り値は (children, headerActions, top) のセット。データロード後にヘッダーの
  /// mutation ボタン（Resize 等）と top（分割プレビュー）も確定させるため、
  /// headerActions / top も同時に返す（tooltip を維持・バグ3 根本対応）。
  final Future<SelectorContent> Function()? asyncContent;

  /// 取得失敗時の Retry コールバック（無ければ null）。
  final VoidCallback? retry;

  const MultiplexerSelectorSheet({
    super.key,
    required this.title,
    required this.icon,
    this.headerActions = const [],
    this.top,
    this.topExpected = false,
    this.asyncContent,
    this.retry,
    required this.children,
  });

  @override
  State<MultiplexerSelectorSheet> createState() =>
      MultiplexerSelectorSheetState();
}

class MultiplexerSelectorSheetState extends State<MultiplexerSelectorSheet> {
  /// ロード結果（null なら loading・エラーは [_loadError] で表現）。
  SelectorContent? _content;
  Object? _loadError;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    if (widget.asyncContent != null) {
      _load();
    }
  }

  void _load() {
    setState(() {
      _loading = true;
      _loadError = null;
      _content = null;
    });
    widget.asyncContent!().then(
      (content) {
        if (!mounted) return;
        setState(() {
          _content = content;
          _loading = false;
        });
      },
      onError: (Object e) {
        if (!mounted) return;
        setState(() {
          _loadError = e;
          _loading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;
    final headerActions = _content?.headerActions ?? widget.headerActions;
    final top = _content?.top ?? widget.top;
    final hasTop = top != null || widget.topExpected;
    final maxHeight = _loading
        ? MediaQuery.sizeOf(context).height * (hasTop ? 0.7 : 0.6)
        : double.infinity;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxHeight),
      child: MuxSheet(
        padding: EdgeInsets.zero,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildHeader(context, tokens, headerActions),
            Container(height: 1, color: tokens.l1),
            if (top != null) ...[top, Container(height: 1, color: tokens.l1)],
            _buildBody(context, tokens),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    MuxTokens tokens,
    List<Widget> headerActions,
  ) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 8),
      child: Row(
        children: [
          Icon(widget.icon, color: tokens.accent, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tokens.textTitle.copyWith(color: tokens.t1),
            ),
          ),
          ...headerActions,
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context, MuxTokens tokens) {
    if (widget.asyncContent != null) {
      if (_loading) {
        return _buildLoading(tokens);
      }
      if (_loadError != null) {
        return _buildError(context, tokens);
      }
      return _buildList(_content?.children ?? const <Widget>[]);
    }
    return _buildList(widget.children);
  }

  Widget _buildLoading(MuxTokens tokens) {
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  children: [
                    Container(
                      width: 20,
                      height: 20,
                      decoration: BoxDecoration(
                        color: tokens.fill2,
                        borderRadius: BorderRadius.circular(MuxRadii.rChip),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FractionallySizedBox(
                            widthFactor: i.isEven ? 0.55 : 0.7,
                            child: Container(
                              height: 12,
                              decoration: BoxDecoration(
                                color: tokens.fill2,
                                borderRadius: BorderRadius.circular(
                                  MuxRadii.rChip,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          FractionallySizedBox(
                            widthFactor: 0.35,
                            child: Container(
                              height: 10,
                              decoration: BoxDecoration(
                                color: tokens.fill2,
                                borderRadius: BorderRadius.circular(
                                  MuxRadii.rChip,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildList(List<Widget> children) {
    if (children.isEmpty) return const SizedBox(height: 16);
    return MuxSection(
      showDivider: true,
      children: [
        for (var i = 0; i < children.length; i++)
          KeyedSubtree(key: ValueKey('sel-child-$i'), child: children[i]),
      ],
    );
  }

  Widget _buildError(BuildContext context, MuxTokens tokens) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, color: tokens.bad),
          const SizedBox(height: 8),
          Text(
            context.l10n.termFailedToLoad,
            style: tokens.textSub.copyWith(color: tokens.t1),
          ),
          if (widget.retry != null) ...[
            const SizedBox(height: 12),
            MuxButton(
              label: context.l10n.termRetry,
              variant: MuxButtonVariant.primary,
              onPressed: () {
                widget.retry!();
                _load();
              },
            ),
          ],
        ],
      ),
    );
  }
}
