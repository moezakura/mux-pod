import 'package:flutter/material.dart';

import '../../../l10n/l10n_ext.dart';
import '../../../services/sftp/file_entry.dart';
import '../../../widgets/mux_row.dart';
import '../../../widgets/mux_sheet.dart';

enum FileAction { open, download, rename, delete }

class FileActionMenu {
  static bool isMarkdown(FileEntry entry) {
    final ext = entry.extension;
    return ext == 'md' || ext == 'markdown';
  }

  static Future<FileAction?> show(BuildContext context, FileEntry entry) {
    return showMuxSheet<FileAction>(
      context,
      builder: (sheetContext, controller) =>
          _FileActionMenuContent(entry: entry, controller: controller),
    );
  }
}

class _FileActionMenuContent extends StatelessWidget {
  final FileEntry entry;
  final MuxSheetController controller;

  const _FileActionMenuContent({required this.entry, required this.controller});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final showOpen = entry.isDirectory || FileActionMenu.isMarkdown(entry);
    final showDownload = !entry.isDirectory && !entry.isSymlink;

    return MuxSheet(
      title: entry.name,
      subtitle: _buildInfoText(),
      leadingIcon: entry.isDirectory
          ? Icons.folder_outlined
          : Icons.description_outlined,
      padding: EdgeInsets.zero,
      child: MuxSection(
        showDivider: true,
        children: [
          if (showOpen)
            _buildActionTile(
              icon: Icons.folder_open,
              label: l10n.fileOpen,
              action: FileAction.open,
            ),
          if (showDownload)
            _buildActionTile(
              icon: Icons.download,
              label: l10n.fileDownload,
              action: FileAction.download,
            ),
          _buildActionTile(
            icon: Icons.edit,
            label: l10n.fileRename,
            action: FileAction.rename,
          ),
          _buildActionTile(
            icon: Icons.delete_outline,
            label: l10n.fileDelete,
            action: FileAction.delete,
            destructive: true,
          ),
        ],
      ),
    );
  }

  String _buildInfoText() {
    final parts = <String>[entry.fullPath];
    if (!entry.isDirectory && entry.size != null) {
      parts.add(entry.formattedSize);
    }
    return parts.join(' · ');
  }

  Widget _buildActionTile({
    required IconData icon,
    required String label,
    required FileAction action,
    bool destructive = false,
  }) {
    return MuxRow(
      leading: Icon(icon),
      title: label,
      destructive: destructive,
      onTap: () => controller.close(action),
    );
  }
}
