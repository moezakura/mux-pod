// ignore_for_file: use_build_context_synchronously

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/l10n_ext.dart';
import '../../providers/download_provider.dart';
import '../../providers/file_browser_provider.dart';
import '../../providers/file_transfer_provider.dart';
import '../../providers/markdown_preview_provider.dart';
import '../../services/sftp/file_entry.dart';
import '../../theme/mux_tokens.dart';
import '../../widgets/mux_badge.dart';
import '../../widgets/mux_button.dart';
import '../../widgets/mux_toast.dart';
import 'file_browser_app_bar.dart';
import 'file_browser_body.dart';
import 'file_browser_dialogs.dart';
import 'file_browser_download_flow.dart';
import 'file_browser_upload_flow.dart';
import 'markdown_preview_screen.dart';
import 'widgets/file_action_menu.dart';
import 'widgets/path_bar.dart';

class FileBrowserScreen extends ConsumerStatefulWidget {
  final String connectionId;
  final String? paneId;

  const FileBrowserScreen({super.key, required this.connectionId, this.paneId});

  @override
  ConsumerState<FileBrowserScreen> createState() => _FileBrowserScreenState();
}

class _FileBrowserScreenState extends ConsumerState<FileBrowserScreen> {
  late final FileBrowserDownloadFlow _downloadFlow;
  bool _selectMode = false;
  final Set<FileEntry> _selectedEntries = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      ref.read(fileBrowserProvider.notifier).initialize(widget.paneId);
    });
    _downloadFlow = FileBrowserDownloadFlow()
      ..attach(ref, onPhaseChanged: _onDownloadPhaseChanged);
  }

  @override
  void dispose() {
    _downloadFlow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(fileBrowserProvider);
    final transferState = ref.watch(fileTransferProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colorScheme = Theme.of(context).colorScheme;
    final tokens = context.mux;

    return PopScope(
      canPop: !_selectMode,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _selectMode) _exitSelectionMode();
      },
      child: Scaffold(
        body: RefreshIndicator(
          onRefresh: () => ref.read(fileBrowserProvider.notifier).refresh(),
          color: tokens.accent,
          backgroundColor: tokens.bg3,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              FileBrowserAppBar(
                state: state,
                isDark: isDark,
                colorScheme: colorScheme,
                selectMode: _selectMode,
                selectedCount: _selectedEntries.length,
                onUpload: () =>
                    runFileBrowserUpload(context, ref, state.currentPath),
                onBatchDownload: _handleBatchDownload,
                onExitSelection: _exitSelectionMode,
              ),
              SliverToBoxAdapter(
                child: PathBar(
                  currentPath: state.currentPath,
                  onPathSelected: (path) {
                    _exitSelectionMode();
                    ref
                        .read(fileBrowserProvider.notifier)
                        .navigateToDirectory(path);
                  },
                ),
              ),
              if (transferState.phase == FileTransferPhase.uploading)
                const SliverToBoxAdapter(child: FileBrowserUploadPanel()),
              FileBrowserBody(
                state: state,
                isDark: isDark,
                selectMode: _selectMode,
                selectedEntries: _selectedEntries,
                onRetry: () => ref.read(fileBrowserProvider.notifier).refresh(),
                onNavigateUp: () {
                  _exitSelectionMode();
                  ref.read(fileBrowserProvider.notifier).navigateUp();
                },
                onEntryTap: _onEntryTap,
                onEntryLongPress: _onEntryLongPress,
                onEntryMenu: _onEntryMenu,
              ),
            ],
          ),
        ),
        floatingActionButton:
            !_selectMode && !state.isLoading && state.error == null
            ? MuxButton(
                label: context.l10n.fileNewFolder,
                icon: Icons.create_new_folder,
                variant: MuxButtonVariant.primary,
                onPressed: () => showCreateDirectoryDialog(context, ref),
              )
            : null,
      ),
    );
  }

  void _onDownloadPhaseChanged(DownloadPhase phase) {
    if (!mounted) return;
    switch (phase) {
      case DownloadPhase.awaitingOverwrite:
        _downloadFlow.handleAwaitingOverwrite(context);
      case DownloadPhase.downloading:
      case DownloadPhase.exporting:
        _downloadFlow.showProgressSheet(context);
      case DownloadPhase.completed:
      case DownloadPhase.cancelled:
      case DownloadPhase.error:
        _showDownloadOutcome(phase);
      default:
        break;
    }
  }

  void _showDownloadOutcome(DownloadPhase phase) {
    final l10n = context.l10n;
    final state = ref.read(downloadProvider);
    if (phase == DownloadPhase.cancelled) {
      showMuxToast(context, message: l10n.fileDownloadCancelled);
      return;
    }
    final summary = l10n.fileDownloadResultSummary(
      state.completedCount,
      state.failedCount,
      state.skippedCount,
    );
    if (phase == DownloadPhase.error ||
        state.failedCount > 0 ||
        state.errorMessage != null) {
      showMuxToast(
        context,
        message: '${l10n.fileDownloadError}: $summary',
        tone: MuxTone.bad,
      );
      return;
    }
    if (state.completedCount == 0 && state.skippedCount > 0) {
      showMuxToast(context, message: summary);
      return;
    }
    showMuxToast(context, message: l10n.fileDownloadComplete, tone: MuxTone.ok);
  }

  void _onEntryTap(FileEntry entry) {
    if (_selectMode) {
      _handleSelectionTap(entry);
    } else {
      _handleEntryTap(context, entry);
    }
  }

  void _onEntryLongPress(FileEntry entry) {
    if (_selectMode && !_canSelect(entry)) return;
    _handleLongPress(context, entry);
  }

  void _onEntryMenu(FileEntry entry) {
    _showActionMenu(context, entry);
  }

  void _handleEntryTap(BuildContext context, FileEntry entry) {
    if (entry.isDirectory) {
      ref
          .read(fileBrowserProvider.notifier)
          .navigateToDirectory(entry.fullPath);
    } else if (FileActionMenu.isMarkdown(entry)) {
      _openMarkdownPreview(context, entry);
    } else {
      _showActionMenu(context, entry);
    }
  }

  void _openMarkdownPreview(BuildContext context, FileEntry entry) {
    final size = entry.size;
    if (size != null && size > maxPreviewBytes) {
      showMuxToast(
        context,
        message:
            '${context.l10n.mdFileTooLargeTitle}: '
            '${context.l10n.mdFileTooLargeMessage(_toMbCeil(size))}',
        tone: MuxTone.warn,
      );
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MarkdownPreviewScreen(
          connectionId: widget.connectionId,
          entry: entry,
        ),
      ),
    );
  }

  static int _toMbCeil(int bytes) => (bytes / (1024 * 1024)).ceil();

  void _handleLongPress(BuildContext context, FileEntry entry) {
    if (!_canSelect(entry)) {
      _showActionMenu(context, entry);
      return;
    }
    setState(() {
      _selectMode = true;
      _selectedEntries.add(entry);
    });
  }

  void _handleSelectionTap(FileEntry entry) {
    if (_canSelect(entry)) {
      setState(() {
        if (!_selectedEntries.remove(entry)) _selectedEntries.add(entry);
      });
      return;
    }
    if (!entry.isDirectory) return;
    _exitSelectionMode();
    ref.read(fileBrowserProvider.notifier).navigateToDirectory(entry.fullPath);
  }

  void _exitSelectionMode() {
    if (!_selectMode && _selectedEntries.isEmpty) return;
    setState(() {
      _selectMode = false;
      _selectedEntries.clear();
    });
  }

  bool _canSelect(FileEntry entry) => !entry.isDirectory && !entry.isSymlink;

  Future<void> _handleBatchDownload() async {
    final entries = _selectedEntries.toList();
    if (entries.isEmpty) return;
    await _downloadFlow.startBatch(entries, context);
  }

  Future<void> _showActionMenu(BuildContext context, FileEntry entry) async {
    final action = await FileActionMenu.show(context, entry);
    if (action == null || !mounted) return;

    switch (action) {
      case FileAction.open:
        if (entry.isDirectory) {
          ref
              .read(fileBrowserProvider.notifier)
              .navigateToDirectory(entry.fullPath);
        } else if (FileActionMenu.isMarkdown(entry)) {
          _openMarkdownPreview(context, entry);
        }
      case FileAction.rename:
        await showRenameDialog(context, ref, entry);
      case FileAction.delete:
        await showDeleteConfirmDialog(context, ref, entry);
      case FileAction.download:
        await _downloadFlow.startSingle(entry);
    }
  }
}
