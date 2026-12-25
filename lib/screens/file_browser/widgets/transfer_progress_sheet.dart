import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../providers/download_provider.dart';
import '../../../services/sftp/transfer_progress.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/file_transfer/transfer_progress_row.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_sheet.dart';

Future<void> showTransferProgressSheet(BuildContext context) {
  return showMuxSheet<void>(
    context,
    builder: (sheetContext, controller) =>
        _TransferProgressSheet(controller: controller),
  );
}

class _TransferProgressSheet extends ConsumerWidget {
  const _TransferProgressSheet({required this.controller});

  final MuxSheetController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(downloadProvider);
    final tokens = context.mux;
    final l10n = context.l10n;

    if (state.phase == DownloadPhase.completed ||
        state.phase == DownloadPhase.cancelled ||
        state.phase == DownloadPhase.error) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && !controller.isClosed) {
          controller.close();
        }
      });
    }

    final total = state.items.length;
    final done = state.completedCount + state.failedCount + state.skippedCount;

    return MuxSheet(
      padding: EdgeInsets.zero,
      foot: MuxButton(
        label: l10n.fileTransferCancel,
        icon: Icons.close,
        onPressed: () {
          ref.read(downloadProvider.notifier).cancel();
        },
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    state.phase == DownloadPhase.exporting
                        ? l10n.fileDownloadExporting
                        : l10n.fileDownload,
                    style: tokens.textSub.copyWith(
                      color: tokens.t1,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Text(
                  l10n.fileTransferOf('$done', '$total'),
                  style: tokens.textMeta,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                LinearProgressIndicator(
                  value: state.fraction,
                  minHeight: 6,
                  color: tokens.accent,
                  backgroundColor: tokens.fill2,
                  borderRadius: BorderRadius.circular(3),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(state.speedLabel, style: tokens.textMeta),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Container(height: 1, color: tokens.l1),
          ListView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: state.items.length,
            itemBuilder: (context, index) =>
                _buildItemRow(context, state.items[index]),
          ),
          Container(height: 1, color: tokens.l1),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _buildItemRow(BuildContext context, DownloadItemState item) {
    final l10n = context.l10n;
    final tokens = context.mux;

    Widget row = TransferProgressRow(
      progress: TransferProgress(
        doneBytes: item.bytesReceived,
        totalBytes: item.totalBytes,
      ),
      label: item.isSkipped
          ? '${item.name}（${l10n.fileSkipAction}）'
          : item.name,
    );

    if (item.isError) {
      row = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          row,
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Text(
              item.errorMessage ?? l10n.fileDownloadError,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: tokens.textMeta.copyWith(color: tokens.bad),
            ),
          ),
        ],
      );
    }
    return row;
  }
}
