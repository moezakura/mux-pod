import 'package:flutter/material.dart';

import '../../providers/download_provider.dart';
import '../../theme/mux_tokens.dart';
import '../../l10n/app_localizations.dart';

/// SnackBar の表示文言と背景色（純関数 [downloadSnackBarDisplay] の出力）。
class DownloadSnackBarDisplay {
  const DownloadSnackBarDisplay({required this.message, this.backgroundColor});

  final String message;
  final Color? backgroundColor;
}

/// phase 遷移時のみ表示仕様を返す。進捗 publish・idle 復帰では null。
DownloadSnackBarDisplay? downloadSnackBarDisplay(
  AppLocalizations l10n,
  DownloadState state,
  DownloadPhase? previousPhase,
) {
  if (previousPhase == state.phase) return null;
  final summary = l10n.fileDownloadResultSummary(
    state.completedCount,
    state.failedCount,
    state.skippedCount,
  );
  switch (state.phase) {
    case DownloadPhase.completed:
      if (state.errorMessage != null) {
        return DownloadSnackBarDisplay(
          message: '${l10n.fileDownloadError}（$summary）',
          backgroundColor: MuxTokens.dark.bad,
        );
      }
      if (state.completedCount == 0 &&
          state.skippedCount > 0 &&
          state.failedCount == 0) {
        return DownloadSnackBarDisplay(message: summary);
      }
      return DownloadSnackBarDisplay(
        message: l10n.fileDownloadComplete,
        backgroundColor: MuxTokens.dark.ok,
      );
    case DownloadPhase.cancelled:
      return DownloadSnackBarDisplay(message: l10n.fileDownloadCancelled);
    case DownloadPhase.error:
      return DownloadSnackBarDisplay(
        message: '${l10n.fileDownloadError}（$summary）',
        backgroundColor: MuxTokens.dark.bad,
      );
    default:
      return null;
  }
}
