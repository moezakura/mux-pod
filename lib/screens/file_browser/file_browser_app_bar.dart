import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/file_browser_provider.dart';
import '../../providers/file_transfer_provider.dart';
import '../../services/sftp/file_entry.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_row.dart';
import '../../widgets/mux_sheet.dart';
import '../../widgets/mux_top_bar.dart';

class FileBrowserAppBar extends ConsumerWidget {
  const FileBrowserAppBar({
    super.key,
    required this.state,
    required this.isDark,
    required this.colorScheme,
    required this.selectMode,
    required this.selectedCount,
    required this.onUpload,
    required this.onBatchDownload,
    required this.onExitSelection,
  });

  final FileBrowserState state;
  final bool isDark;
  final ColorScheme colorScheme;
  final bool selectMode;
  final int selectedCount;
  final VoidCallback onUpload;
  final VoidCallback onBatchDownload;
  final VoidCallback onExitSelection;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPop = ModalRoute.of(context)?.canPop ?? false;
    final leading = canPop ? const MuxTopBarBackButton() : null;

    if (selectMode) {
      return _sliver(
        context,
        MuxTopBar(
          title: context.l10n.fileSelectedCount(selectedCount),
          actions: [
            MuxIconButton(
              icon: Icons.download,
              tooltip: context.l10n.fileBatchDownload,
              onPressed: selectedCount == 0 ? null : onBatchDownload,
            ),
            MuxIconButton(
              icon: Icons.close,
              tooltip: context.l10n.fileClearSelection,
              onPressed: onExitSelection,
            ),
          ],
        ),
      );
    }

    final transferState = ref.watch(fileTransferProvider);
    final transferInProgress =
        transferState.phase == FileTransferPhase.uploading;
    final dirName = state.currentPath == '/'
        ? '/'
        : state.currentPath.split('/').where((s) => s.isNotEmpty).lastOrNull ??
              '/';

    return _sliver(
      context,
      MuxTopBar(
        title: dirName,
        subtitle: state.currentPath,
        leading: leading,
        actions: [
          MuxIconButton(
            icon: Icons.upload_file,
            tooltip: context.l10n.fileUploadAction,
            onPressed: transferInProgress ? null : onUpload,
          ),
          MuxIconButton(
            icon: state.showHidden ? Icons.visibility : Icons.visibility_off,
            tooltip: state.showHidden
                ? context.l10n.fileHideHiddenFiles
                : context.l10n.fileShowHiddenFiles,
            onPressed: () =>
                ref.read(fileBrowserProvider.notifier).toggleShowHidden(),
          ),
          MuxIconButton(
            icon: Icons.sort,
            tooltip: context.l10n.fileSort,
            onPressed: () => _showSortSheet(context, ref, state),
          ),
        ],
      ),
    );
  }

  Widget _sliver(BuildContext context, MuxTopBar topBar) {
    final media = MediaQuery.of(context);
    final slim = media.viewInsets.bottom > 0 || media.size.height < 520;
    final extent =
        (slim ? MuxSizes.topBarSlim : MuxSizes.topBar) + media.padding.top;
    return SliverPersistentHeader(
      pinned: true,
      floating: true,
      delegate: _MuxTopBarHeaderDelegate(topBar, extent),
    );
  }
}

class _MuxTopBarHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _MuxTopBarHeaderDelegate(this.child, this.extent);

  final Widget child;
  final double extent;

  @override
  double get minExtent => extent;

  @override
  double get maxExtent => extent;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) => child;

  @override
  bool shouldRebuild(covariant _MuxTopBarHeaderDelegate oldDelegate) =>
      oldDelegate.child != child || oldDelegate.extent != extent;
}

Future<void> _showSortSheet(
  BuildContext context,
  WidgetRef ref,
  FileBrowserState state,
) async {
  final selection = await showMuxSheet<_SortSelection>(
    context,
    builder: (sheetContext, controller) {
      final tokens = sheetContext.mux;
      return MuxSheet(
        title: sheetContext.l10n.fileSort,
        cancelLabel: sheetContext.l10n.appCancel,
        onCancel: () => controller.close(),
        scrollable: false,
        child: MuxSection(
          showDivider: true,
          children: [
            for (final option in SortOption.values)
              MuxRow(
                title: _sortOptionLabel(sheetContext, option),
                selected: state.sortOption == option,
                trailing: state.sortOption == option
                    ? Icon(Icons.check, size: 20, color: tokens.accentInk)
                    : null,
                onTap: () => controller.close(_SortSelection(option: option)),
              ),
            MuxRow(
              leading: Icon(
                state.sortAscending ? Icons.arrow_upward : Icons.arrow_downward,
                size: 18,
              ),
              title: state.sortAscending
                  ? sheetContext.l10n.fileSortAscending
                  : sheetContext.l10n.fileSortDescending,
              onTap: () => controller.close(
                const _SortSelection(isDirectionToggle: true),
              ),
            ),
          ],
        ),
      );
    },
  );
  if (selection == null || !context.mounted) return;
  final notifier = ref.read(fileBrowserProvider.notifier);
  if (selection.isDirectionToggle) {
    notifier.setSort(state.sortOption, ascending: !state.sortAscending);
  } else {
    notifier.setSort(selection.option!);
  }
}

String _sortOptionLabel(BuildContext context, SortOption option) {
  final l10n = context.l10n;
  return switch (option) {
    SortOption.name => l10n.fileSortName,
    SortOption.size => l10n.fileSortSize,
    SortOption.date => l10n.fileSortDate,
    SortOption.type => l10n.fileSortType,
  };
}

class _SortSelection {
  final SortOption? option;
  final bool isDirectionToggle;

  const _SortSelection({this.option, this.isDirectionToggle = false});
}
