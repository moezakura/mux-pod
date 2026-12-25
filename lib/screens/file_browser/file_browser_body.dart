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
        hasScrollBody: false,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: tokens.t3,
                ),
              ),
              const SizedBox(height: 12),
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
                Icon(Icons.warning_amber_rounded, size: 40, color: tokens.bad),
                const SizedBox(height: 12),
                Text(
                  context.l10n.fileErrorOccurred,
                  textAlign: TextAlign.center,
                  style: tokens.textSub.copyWith(
                    fontWeight: FontWeight.w600,
                    color: tokens.t1,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  state.error!,
                  textAlign: TextAlign.center,
                  style: tokens.textMeta,
                ),
                const SizedBox(height: 20),
                MuxButton(
                  label: context.l10n.fileRetry,
                  icon: Icons.refresh,
                  variant: MuxButtonVariant.primary,
                  minHeight: 44,
                  onPressed: onRetry,
                ),
              ],
            ),
          ),
        ),
      );
    }

    final entries = state.displayEntries;
    final hasParent = state.currentPath != '/';

    if (entries.isEmpty && !hasParent) {
      return SliverFillRemaining(
        hasScrollBody: false,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.folder_open_outlined, size: 40, color: tokens.t3),
                const SizedBox(height: 12),
                Text(
                  context.l10n.fileEmptyDirectory,
                  textAlign: TextAlign.center,
                  style: tokens.textSub.copyWith(color: tokens.t3),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final rowCount = entries.length + (hasParent ? 1 : 0);

    return SliverPadding(
      padding: const EdgeInsets.only(top: 4, bottom: 88),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate((context, index) {
          final Widget row;
          if (hasParent && index == 0) {
            row = MuxRow(
              leading: const Icon(Icons.subdirectory_arrow_left),
              title: '..',
              onTap: onNavigateUp,
            );
          } else {
            final entry = entries[index - (hasParent ? 1 : 0)];
            row = _buildFileListTile(entry);
          }
          if (index == rowCount - 1) return row;
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              row,
              Container(
                height: 1,
                margin: const EdgeInsets.only(left: 62),
                color: tokens.l1,
              ),
            ],
          );
        }, childCount: rowCount),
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
