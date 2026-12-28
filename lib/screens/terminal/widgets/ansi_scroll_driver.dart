import 'dart:async';

import 'package:flutter/material.dart';

import '../../../services/terminal/ansi_parser.dart' show ParsedLine;
import 'ansi_display_model.dart';
import 'ansi_follow_target.dart';

/// スクロールドライバー（垂直スクロール所有と制御命令・P3-2）。
///
/// - 外部（親）から [ScrollController] が渡されていれば参照のみ・絶対に
///   dispose しない。未指定のときは内部生成し dispose 時に破棄する。
/// - スクロール命令 5 種（jumpToLineFromTop / scrollToBottom / followToBottom /
///   scrollToTop / scrollToCaret）は従来の `AnsiTextViewState` の実装を移設。
///   mounted ガードは [AnsiScrollDriverHost.isActive] を使用する。
class AnsiScrollDriver {
  /// スクロール計算に使う表示モデル（行高・パース済み行キャッシュ）。
  final AnsiDisplayModel content;

  /// State 側のホスト（mounted・外部 controller・パネル寸法・解決済みカーソル）。
  final AnsiScrollDriverHost host;

  ScrollController? _internalVerticalScrollController;

  AnsiScrollDriver({required this.content, required this.host});

  /// 外部 controller が渡されていない場合のみ内部で生成する。
  void attach() {
    if (host.externalVerticalScrollController == null) {
      _internalVerticalScrollController = ScrollController();
    }
  }

  /// 垂直スクロールコントローラー（外部優先）。
  ScrollController get controller =>
      host.externalVerticalScrollController ??
      _internalVerticalScrollController!;

  /// 内部生成時のみ破棄する（外部 controller は親所有）。
  void dispose() {
    _internalVerticalScrollController?.dispose();
  }

  /// 指定した行インデックスがビューポート最上部に来るよう即座にスクロールする。
  ///
  /// 履歴プリペンド後、「直前に最上部だった行」を同じ位置に留めるために使う
  /// （追加行数ぶん絶対位置で移動するので、途中位置へ飛ばない）。
  void jumpToLineFromTop(int lineIndex, [int attempt = 0]) {
    if (!host.isActive || !controller.hasClients) return;
    final pos = controller.position;
    final target = lineIndex * content.lineHeight;
    // 巨大コンテンツでは Sliver が末尾までレイアウトされるまで maxScrollExtent が
    // 小さいまま。現在の最大までジャンプして遅延ビルドを進め、ターゲットに届くまで
    // 数フレーム繰り返す。
    if (pos.maxScrollExtent + 1.0 < target && attempt < 60) {
      controller.jumpTo(pos.maxScrollExtent);
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => jumpToLineFromTop(lineIndex, attempt + 1),
      );
      return;
    }
    controller.jumpTo(target.clamp(0.0, pos.maxScrollExtent));
  }

  /// Offset of the newest position ([followTargetOffset]), or null if no list
  /// is attached or if it has no layout yet.
  double? followOffset() {
    if (!host.isActive || !controller.hasClients) return null;
    final pos = controller.position;
    if (!pos.hasViewportDimension || !pos.hasContentDimensions) return null;
    final lines = content.parsedLinesCache;
    if (lines == null) return pos.maxScrollExtent;
    return followTargetOffset(
      rowCount: lines.length,
      firstPaneRow: _firstPaneRow(lines),
      caretRow: host.resolvedCaret.draw ? _caretLineIndex(lines) : -1,
      isBlank: (row) => content.isBlankLine(lines[row]),
      rowHeight: content.lineHeight,
      viewportHeight: pos.viewportDimension,
      maxScrollExtent: pos.maxScrollExtent,
    );
  }

  /// Index of the first pane row. The rows before it are history.
  int _firstPaneRow(List<ParsedLine> lines) =>
      lines.length >= host.paneHeight ? lines.length - host.paneHeight : 0;

  /// カーソル行インデックスを計算（build内と同じロジック）。
  int _caretLineIndex(List<ParsedLine> lines) =>
      _firstPaneRow(lines) + host.resolvedCaret.y;

  /// 一番下までスクロール（[followOffset] の位置）
  ///
  /// 完了（または中断）時に解決される Future を返す。呼び出し側は
  /// プログラマティックスクロール中の追従抑制解除タイミングに使える
  /// （fire-and-forget の既存呼び出しは変更なしで動作する）。
  Future<void> scrollToBottom() {
    final completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = followOffset();
      if (target == null) {
        completer.complete();
        return;
      }
      completer.complete(
        controller.animateTo(
          target,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
      );
    });
    return completer.future;
  }

  /// コンテンツ追従で最下部へジャンプする（自動スクロール・Issue #87）。
  ///
  /// アニメーションを伴わない即時ジャンプで、ポーリング更新ごとに
  /// 最下部ピン留め中の位置ズレを補正する。
  ///
  /// コンテンツ反映（ValueNotifier → 再構築 → レイアウト）がこの呼び出しの
  /// 後ろで行われるケースがあるため、[followOffset] が変わっている間は
  /// 数フレームだけ追試する（[jumpToLineFromTop] の遅延ビルド対策と同型）。
  ///
  /// [canFollow] is read before each jump, so that a drag that starts between
  /// two attempts ends them.
  void followToBottom({required bool Function() canFollow, int attempt = 0}) {
    if (!canFollow()) return;
    final before = followOffset();
    if (before == null) return;
    if (before != controller.position.pixels) {
      controller.jumpTo(before);
    }
    if (attempt >= 8) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = followOffset();
      if (target == null) return;
      // レイアウト遅延で目標がまだ変わっている間、またはまだ目標に
      // 届いていない間は追試する（バースト出力で追従が取りこぼされる
      // 事態を防ぐ・上限 6 フレーム）。
      if (target != before || target > controller.position.pixels) {
        followToBottom(canFollow: canFollow, attempt: attempt + 1);
      }
    });
  }

  /// 一番上までスクロール
  void scrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (controller.hasClients) {
        controller.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  /// カーソル位置までスクロール
  void scrollToCaret() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!host.isActive) return;
      if (!controller.hasClients) return;

      final parsedLines = content.parsedLinesCache;
      if (parsedLines == null || parsedLines.isEmpty) return;

      // Phase 4: herdr caret が与えられた場合は caret.y を使う（位置不明・
      // 非表示は画面側で scrollToCaret を呼ばないため、ここでは単純に解決値）。
      final cursorLineIndex = _caretLineIndex(parsedLines);

      // カーソル行のスクロールオフセット
      final targetOffset = cursorLineIndex * content.lineHeight;

      // ビューポート高さを考慮し、カーソル行が中央付近に来るよう調整
      final viewportHeight = controller.position.viewportDimension;
      final centeredOffset =
          targetOffset - (viewportHeight / 2) + (content.lineHeight / 2);

      // 有効範囲にクランプ
      final maxExtent = controller.position.maxScrollExtent;
      final clampedOffset = centeredOffset.clamp(0.0, maxExtent);

      controller.animateTo(
        clampedOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  /// 現在描画中の行の範囲（0-based、両端含む。
  /// `[i_top, i_bot]`）。
  ///
  /// 固定 `itemExtent`（[AnsiDisplayModel.lineHeight]）のリストであることを
  /// 利用し、スクロールオフセットとビューポート高さから直接算出する
  /// （`scrollToCaret` と同じ `parsedLinesCache`/`lineHeight` を使用）。
  /// controller 未接続・行が無い・lineHeight が不正なときは `null`
  /// （呼び出し側は次フレームで 1 回だけ再試行する）。
  ({int top, int bottom})? visibleLineRange() {
    if (!host.isActive || !controller.hasClients) return null;
    final lines = content.parsedLinesCache;
    if (lines == null || lines.isEmpty) return null;
    final lineHeight = content.lineHeight;
    if (lineHeight <= 0) return null;

    final pos = controller.position;
    final lastIndex = lines.length - 1;
    final top = (pos.pixels / lineHeight).floor().clamp(0, lastIndex);
    final bottomRaw =
        ((pos.pixels + pos.viewportDimension) / lineHeight).ceil() - 1;
    final bottom = bottomRaw.clamp(top, lastIndex);
    return (top: top, bottom: bottom);
  }
}

/// [AnsiScrollDriver] が State から読み取るホストインターフェース。
abstract class AnsiScrollDriverHost {
  /// 外部から渡された垂直スクロールコントローラー（なければ null）。
  ScrollController? get externalVerticalScrollController;

  /// ペインの文字高さ（`widget.paneHeight`）。
  int get paneHeight;

  /// 解決済みカーソル位置（`widget.caret` 反映）。
  ({int x, int y, bool draw}) get resolvedCaret;

  /// State が生きているか（= mounted）。
  bool get isActive;
}
