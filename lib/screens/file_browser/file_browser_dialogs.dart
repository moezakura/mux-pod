// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/file_browser_provider.dart';
import '../../services/sftp/file_entry.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_text_field.dart';
import '../../widgets/mux_toast.dart';

Future<void> showRenameDialog(
  BuildContext context,
  WidgetRef ref,
  FileEntry entry,
) async {
  final l10n = context.l10n;
  final textController = TextEditingController(text: entry.name);

  final newName = await showMuxSheet<String>(
    context,
    builder: (sheetContext, sheetController) => MuxSheet(
      title: l10n.fileRename,
      cancelLabel: l10n.appCancel,
      doneLabel: l10n.fileRenameConfirm,
      scrollable: false,
      onCancel: () => sheetController.close(),
      onDone: () => sheetController.close(textController.text),
      child: MuxTextField(
        controller: textController,
        autofocus: true,
        onSubmitted: (value) => sheetController.close(value),
      ),
    ),
  );

  textController.dispose();

  if (newName != null &&
      newName.isNotEmpty &&
      newName != entry.name &&
      context.mounted) {
    final success = await ref
        .read(fileBrowserProvider.notifier)
        .rename(entry, newName);
    if (context.mounted) {
      showMuxToast(
        context,
        message: success ? l10n.fileRenameSuccess : l10n.fileRenameFailure,
        tone: success ? MuxTone.ok : MuxTone.bad,
      );
    }
  }
}

Future<void> showDeleteConfirmDialog(
  BuildContext context,
  WidgetRef ref,
  FileEntry entry,
) async {
  final l10n = context.l10n;
  final confirmed = await showMuxConfirm(
    context,
    title: l10n.fileDeleteConfirmTitle,
    message: l10n.fileDeleteConfirmMessage(
      entry.isDirectory ? l10n.fileTypeDirectory : l10n.fileTypeFile,
      entry.name,
    ),
    confirmLabel: l10n.fileDelete,
    cancelLabel: l10n.appCancel,
    destructive: true,
  );

  if (confirmed && context.mounted) {
    final success = await ref.read(fileBrowserProvider.notifier).delete(entry);
    if (context.mounted) {
      showMuxToast(
        context,
        message: success ? l10n.fileDeleteSuccess : l10n.fileDeleteFailure,
        tone: success ? MuxTone.ok : MuxTone.bad,
      );
    }
  }
}

Future<void> showCreateDirectoryDialog(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = context.l10n;
  final textController = TextEditingController();

  final name = await showMuxSheet<String>(
    context,
    builder: (sheetContext, sheetController) => MuxSheet(
      title: l10n.fileNewFolder,
      cancelLabel: l10n.appCancel,
      doneLabel: l10n.fileCreate,
      scrollable: false,
      onCancel: () => sheetController.close(),
      onDone: () => sheetController.close(textController.text),
      child: MuxTextField(
        controller: textController,
        autofocus: true,
        hintText: l10n.fileFolderNameHint,
        onSubmitted: (value) => sheetController.close(value),
      ),
    ),
  );

  textController.dispose();

  if (name != null && name.isNotEmpty && context.mounted) {
    final success = await ref
        .read(fileBrowserProvider.notifier)
        .createDirectory(name);
    if (context.mounted) {
      showMuxToast(
        context,
        message: success
            ? l10n.fileCreateFolderSuccess
            : l10n.fileCreateFolderFailure,
        tone: success ? MuxTone.ok : MuxTone.bad,
      );
    }
  }
}
