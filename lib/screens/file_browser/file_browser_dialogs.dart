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

String? _nonBlankName(String value) => value.trim().isEmpty ? null : value;

Future<void> showRenameDialog(
  BuildContext context,
  WidgetRef ref,
  FileEntry entry,
) async {
  final l10n = context.l10n;

  final newName = await showMuxSheet<String>(
    context,
    builder: (sheetContext, sheetController) => _NameInputSheet(
      title: l10n.fileRename,
      cancelLabel: l10n.appCancel,
      doneLabel: l10n.fileRenameConfirm,
      initialValue: entry.name,
      onClose: (value) => sheetController.close(value),
    ),
  );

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

  final name = await showMuxSheet<String>(
    context,
    builder: (sheetContext, sheetController) => _NameInputSheet(
      title: l10n.fileNewFolder,
      cancelLabel: l10n.appCancel,
      doneLabel: l10n.fileCreate,
      hintText: l10n.fileFolderNameHint,
      initialValue: '',
      onClose: (value) => sheetController.close(value),
    ),
  );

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

class _NameInputSheet extends StatefulWidget {
  const _NameInputSheet({
    required this.title,
    required this.cancelLabel,
    required this.doneLabel,
    required this.initialValue,
    required this.onClose,
    this.hintText,
  });

  final String title;
  final String cancelLabel;
  final String doneLabel;
  final String initialValue;
  final String? hintText;
  final ValueChanged<String?> onClose;

  @override
  State<_NameInputSheet> createState() => _NameInputSheetState();
}

class _NameInputSheetState extends State<_NameInputSheet> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() => widget.onClose(_nonBlankName(_controller.text));

  @override
  Widget build(BuildContext context) {
    return MuxSheet(
      title: widget.title,
      cancelLabel: widget.cancelLabel,
      doneLabel: widget.doneLabel,
      scrollable: false,
      onCancel: () => widget.onClose(null),
      onDone: _submit,
      child: MuxTextField(
        controller: _controller,
        autofocus: true,
        autocorrect: false,
        enableSuggestions: false,
        textInputAction: TextInputAction.done,
        hintText: widget.hintText,
        onSubmitted: (_) => _submit(),
      ),
    );
  }
}
