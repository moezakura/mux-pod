// ignore_for_file: use_build_context_synchronously

import 'dart:ui' as ui;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/file_browser_provider.dart';
import '../../providers/file_transfer_provider.dart';
import '../../services/sftp/overwrite_choice.dart';
import '../../services/sftp/transfer_progress.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/dialogs/overwrite_confirm_dialog.dart';
import '../../widgets/file_transfer/transfer_progress_row.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_toast.dart';

Future<void> runFileBrowserUpload(
  BuildContext context,
  WidgetRef ref,
  String remoteDir,
) async {
  final l10n = context.l10n;
  List<PlatformFile> files;
  try {
    files = await FilePicker.pickFiles(type: FileType.any);
  } catch (_) {
    files = [];
  }
  if (!context.mounted || files.isEmpty) return;

  final notifier = ref.read(fileTransferProvider.notifier);
  await notifier.prepare(files: files, remoteDir: remoteDir);
  if (!context.mounted) return;

  var transferState = ref.read(fileTransferProvider);
  if (transferState.phase == FileTransferPhase.error) {
    showMuxToast(
      context,
      message: l10n.fileUploadSshUnavailable,
      tone: MuxTone.bad,
    );
    notifier.reset();
    return;
  }

  while (ref.read(fileTransferProvider).hasConflicts) {
    if (!context.mounted) {
      notifier.reset();
      return;
    }
    final current = ref.read(fileTransferProvider);
    final index = current.conflictIndexes.first;
    final item = current.items[index];
    final result = await showOverwriteConfirmDialog(
      context,
      fileName: item.fileName,
      mode: OverwriteDialogMode.single,
    );
    if (!context.mounted) {
      notifier.reset();
      return;
    }
    if (result == null || result.choice == OverwriteChoice.cancel) {
      notifier.reset();
      showMuxToast(context, message: l10n.fileUploadCancelled);
      return;
    }
    notifier.setConflictResolution(
      index,
      result.choice == OverwriteChoice.overwrite
          ? ConflictResolution.overwrite
          : ConflictResolution.rename,
    );
  }

  await notifier.start();
  if (!context.mounted) return;
  transferState = ref.read(fileTransferProvider);

  final doneItems = transferState.items
      .where((item) => item.status == FileTransferItemStatus.done)
      .toList();
  final failedCount = transferState.items
      .where((item) => item.status == FileTransferItemStatus.failed)
      .length;
  if (transferState.phase == FileTransferPhase.cancelled) {
    showMuxToast(context, message: l10n.fileUploadCancelled);
  } else if (doneItems.isEmpty) {
    showMuxToast(context, message: l10n.fileUploadAllFailed, tone: MuxTone.bad);
  } else if (failedCount > 0) {
    showMuxToast(
      context,
      message: l10n.fileUploadPartialFailure(
        failedCount,
        transferState.items.length,
      ),
      tone: MuxTone.bad,
    );
  } else if (doneItems.length == 1) {
    showMuxToast(
      context,
      message: l10n.fileUploadSuccessSingle(
        doneItems.first.remotePath ?? doneItems.first.fileName,
      ),
      tone: MuxTone.ok,
    );
  } else {
    showMuxToast(
      context,
      message: l10n.fileUploadSuccessMulti(doneItems.length, remoteDir),
      tone: MuxTone.ok,
    );
  }

  if (doneItems.isNotEmpty) {
    await ref.read(fileBrowserProvider.notifier).refresh();
  }
}

class FileBrowserUploadPanel extends ConsumerWidget {
  const FileBrowserUploadPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transferState = ref.watch(fileTransferProvider);
    final l10n = context.l10n;
    final tokens = context.mux;
    final activeIndexes = [
      for (var i = 0; i < transferState.items.length; i++)
        if (transferState.items[i].status == FileTransferItemStatus.uploading)
          i,
    ];

    return Container(
      decoration: BoxDecoration(
        color: tokens.bg4,
        border: Border(bottom: BorderSide(color: tokens.l1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              MuxSpacing.pagePad,
              MuxSpacing.gapSm,
              MuxSpacing.gapSm,
              0,
            ),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final scaledText = MediaQuery.textScalerOf(
                  context,
                ).scale(tokens.textMeta.fontSize ?? 13);
                final compact = constraints.maxWidth < 340 || scaledText > 17;
                final spinner = SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: tokens.accent,
                  ),
                );
                final count = Text(
                  l10n.fileUploadCount(
                    transferState.settledCount,
                    transferState.items.length,
                  ),
                  style: tokens.textMeta.copyWith(
                    color: tokens.t1,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
                );
                final cancel = MuxButton(
                  label: l10n.fileUploadCancelAll,
                  icon: Icons.close,
                  variant: MuxButtonVariant.quiet,
                  onPressed: () =>
                      ref.read(fileTransferProvider.notifier).cancelAll(),
                );
                if (!compact) {
                  return Row(
                    children: [
                      spinner,
                      const SizedBox(width: MuxSpacing.gapSm),
                      Expanded(child: count),
                      const SizedBox(width: MuxSpacing.gapSm),
                      cancel,
                    ],
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        spinner,
                        const SizedBox(width: MuxSpacing.gapSm),
                        Expanded(child: count),
                      ],
                    ),
                    Align(alignment: Alignment.centerRight, child: cancel),
                  ],
                );
              },
            ),
          ),
          for (final index in activeIndexes)
            TransferProgressRow(
              key: ValueKey('transfer-row-$index'),
              progress:
                  transferState.items[index].progress ??
                  TransferProgress(
                    doneBytes: 0,
                    totalBytes: transferState.items[index].totalBytes,
                  ),
              label: transferState.items[index].fileName,
              onCancel: () =>
                  ref.read(fileTransferProvider.notifier).cancelFile(index),
            ),
          const SizedBox(height: MuxSpacing.gapXs),
        ],
      ),
    );
  }
}
