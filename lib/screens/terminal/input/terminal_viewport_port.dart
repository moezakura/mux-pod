import 'package:flutter/widgets.dart';

import '../widgets/ansi_text_view.dart' show AnsiTextViewState;

/// `GlobalKey<AnsiTextViewState>` を唯一の窓口として viewport 操作を公開する
/// 中立 seam。
///
/// HEAD の `_ansiTextViewKey.currentState?.…` 直接呼出（9 箇所）をここへ
/// 集約する。呼び出しはすべて `?.` の null 許容を維持する（`AnsiTextView` が
/// 組み立てられる前・破棄後は無害 no-op）。
class TerminalViewportPort {
  TerminalViewportPort(this.widgetKey);

  /// `AnsiTextView(key: …)` に渡す GlobalKey（root build が使用）。
  final GlobalKey<AnsiTextViewState> widgetKey;

  AnsiTextViewState? get _view => widgetKey.currentState;

  /// 末尾へスクロール（AnsiTextView `scrollToBottom` への即時委譲）。
  Future<void> scrollToBottom() async {
    await _view?.scrollToBottom();
  }

  /// Offset of the newest position, null without a laid out view.
  double? followOffset() => _view?.followOffset();

  /// 上端からの行数補正（`jumpToLineFromTop` への即時委譲）。
  void jumpToLineFromTop(int lineIndex) => _view?.jumpToLineFromTop(lineIndex);

  /// 最下部への追従ジャンプ（`followToBottom` への即時委譲・follow controller が利用）。
  void followToBottom({required bool Function() canFollow}) =>
      _view?.followToBottom(canFollow: canFollow);

  /// キャレット位置へスクロール（**即時・Raw**。C1 の guarded 版は
  /// `TerminalScrollFollowController.scrollToCaret` が提供する別物）。
  void scrollToCaret() => _view?.scrollToCaret();

  /// ズームをリセット（ui のメニュー `resetZoom` が利用）。
  void resetZoom() => _view?.resetZoom();

  /// 現在描画中の行の範囲（上端・下端の行インデックス `[i_top, i_bot]`。
  /// `AnsiTextView.visibleLineRange` への即時委譲）。`AnsiTextView` が
  /// 組み立てられる前・破棄後・レイアウト未確定は `null`。
  ({int top, int bottom})? visibleLineRange() => _view?.visibleLineRange();

  /// 直近の本文のプレーンテキスト行（`HerdrScrollbackLinkReader.
  /// bodyLinesFor` が使う。`AnsiTextView.bodyLineTexts` への即時委譲）。
  /// `AnsiTextView` が組み立てられる前・破棄後は `null`。
  List<String>? bodyLineTexts() => _view?.bodyLineTexts();
}
