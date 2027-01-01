// ペイン/ウィンドウの close 確認ダイアログ（UI 表示・mutation と分離）。
import '../../../../providers/tmux_provider.dart';
import '../../../../widgets/mux_badge.dart';
import '../../../../widgets/mux_sheet.dart';
import '../../../../widgets/mux_toast.dart';
import '../../../l10n/l10n_ext.dart';
import 'session_env.dart';
import 'session_runtime.dart';

/// 破壊的操作の確認 UI（TmuxSessionMutations から呼ばれ、実行を委譲する）。
class SessionConfirmDialogs {
  SessionConfirmDialogs(this.env, this.runtime);

  final SessionEnv env;
  final SessionRuntimeController runtime;

  /// 確認後は [onConfirm]（killPane 実行）を呼ぶ。
  void confirmAndKillPane({
    required String paneId,
    required String paneTitle,
    required bool isLastPane,
    required bool isLastWindow,
    required void Function() onConfirm,
  }) {
    final context = env.host.context;
    final l10n = context.l10n;
    final message = isLastPane && isLastWindow
        ? l10n.termClosePaneLastWindowLastPane
        : isLastPane
        ? l10n.termClosePaneLastPane
        : l10n.termClosePaneConfirm(paneTitle);
    showMuxConfirm(
      context,
      title: l10n.termClosePaneTitle,
      message: message,
      confirmLabel: l10n.termClose,
      cancelLabel: l10n.termCancel,
      destructive: true,
    ).then((confirmed) {
      if (!confirmed) return;
      final currentWindow = env.ref.read(tmuxProvider).activeWindow;
      if (currentWindow == null ||
          !currentWindow.panes.any((p) => p.id == paneId)) {
        if (env.host.isMounted) {
          final context = env.host.context;
          if (context.mounted) {
            showMuxToast(
              context,
              message: context.l10n.termPaneNoLongerExists,
              tone: MuxTone.warn,
            );
          }
        }
        return;
      }
      onConfirm();
    });
  }

  /// 確認後は [onConfirm]（killWindow 実行）を呼ぶ。
  void confirmAndKillWindow({
    required String sessionName,
    required int windowIndex,
    required String windowName,
    required bool isLastWindow,
    required void Function(bool wasActiveWindow) onConfirm,
  }) {
    final context = env.host.context;
    final l10n = context.l10n;
    showMuxConfirm(
      context,
      title: l10n.termCloseWindowTitle,
      message: isLastWindow
          ? l10n.termCloseWindowLast
          : l10n.termCloseWindowConfirm(windowName),
      confirmLabel: l10n.termClose,
      cancelLabel: l10n.termCancel,
      destructive: true,
    ).then((confirmed) {
      if (!confirmed) return;
      final wasActive =
          windowIndex == env.ref.read(tmuxProvider).activeWindowIndex;
      onConfirm(wasActive);
    });
  }
}
