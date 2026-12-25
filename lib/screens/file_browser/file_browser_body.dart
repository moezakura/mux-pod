import 'package:flutter/material.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/file_browser_provider.dart';
import '../../services/sftp/file_entry.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import 'widgets/file_list_tile.dart';

class FileBrowserBody extends StatelessWidget {
  const FileBrowserBody({
    super.key,
    required this.state,
    required this.isDark,
    required this.selectMode,
    required this.selectedEntries,
    required this.onRetry,
    required this.onNavigateUp,
    required this.onEntryTap,
    required this.onEntryLongPress,
    required this.onEntryMenu,
  });

  final FileBrowserState state;
  final bool isDark;
  final bool selectMode;
  final Set<FileEntry> selectedEntries;
  final VoidCallback onRetry;
  final VoidCallback onNavigateUp;
  final ValueChanged<FileEntry> onEntryTap;
  final ValueChanged<FileEntry> onEntryLongPress;
  final ValueChanged<FileEntry> onEntryMenu;

  @override
  Widget build(BuildContext context) {
    final tokens = context.mux;

    if (state.isLoading) {
      return SliverFillRemaining(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: tokens.accent),
              const SizedBox(height: 16),
              Text(context.l10n.fileLoading, style: tokens.textMeta),
            ],
          ),
        ),
      );
    }

    if (state.error != null) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.warning_amber_rounded, size: 48, color: tokens.bad),
                const SizedBox(height: 16),
                Text(
                  context.l10n.fileErrorOccurred,
                  style: tokens.textSub.copyWith(
                    fontWeight: FontWeight.w600,
                    color: tokens.t1,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  state.error!,
                  textAlign: TextAlign.center,
                  style: tokens.textMeta,
                ),
                const SizedBox(height: 24),
                MuxButton(
                  label: context.l10n.fileRetry,
                  icon: Icons.refresh,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final entries = state.displayEntries;

    if (entries.isEmpty) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.folder_open, size: 48, color: tokens.t3),
              const SizedBox(height: 16),
              Text(
                context.l10n.fileEmptyDirectory,
                style: tokens.textSub.copyWith(color: tokens.t3),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.only(bottom: 80),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          if (state.currentPath != '/') {
            if (index == 0) {
              return MuxRow(
                leading: const Icon(Icons.subdirectory_arrow_left, size: 24),
                title: '..',
                onTap: onNavigateUp,
              );
            }
            return _buildFileListTile(entries[index - 1]);
          }
          return _buildFileListTile(entries[index]);
        }, childCount: entries.length + (state.currentPath != '/' ? 1 : 0)),
      ),
    );
  }

  Widget _buildFileListTile(FileEntry entry) {
    return FileListTile(
      entry: entry,
      selectionMode: selectMode,
      selected: selectedEntries.contains(entry),
      onTap: () => onEntryTap(entry),
      onLongPress: () => onEntryLongPress(entry),
      onMenuPressed: () => onEntryMenu(entry),
    );
  }
}
