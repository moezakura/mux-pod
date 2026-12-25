import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../services/sftp/file_entry.dart';
import '../../../theme/mux_tokens.dart';
import '../../../widgets/mux_button.dart';
import '../../../widgets/mux_row.dart';

class FileListTile extends StatelessWidget {
  final FileEntry entry;
  final VoidCallback onTap;
  final VoidCallback onLongPress;
  final VoidCallback onMenuPressed;
  final bool selectionMode;
  final bool selected;

  const FileListTile({
    super.key,
    required this.entry,
    required this.onTap,
    required this.onLongPress,
    required this.onMenuPressed,
    this.selectionMode = false,
    this.selected = false,
  });

  bool get _selectable => !entry.isDirectory && !entry.isSymlink;

  @override
  Widget build(BuildContext context) {
    return MuxRow(
      selected: selectionMode && selected,
      leading: _buildIcon(context),
      title: entry.name,
      subtitle: _buildSubtitle(),
      trailing: _buildTrailing(context),
      onTap: onTap,
      onLongPress: onLongPress,
    );
  }

  Widget? _buildTrailing(BuildContext context) {
    if (selectionMode) {
      if (!_selectable) return null;
      return Checkbox(
        value: selected,
        activeColor: context.mux.accentFill,
        onChanged: (_) => onTap(),
      );
    }
    return MuxIconButton(
      icon: Icons.more_vert,
      tooltip: MaterialLocalizations.of(context).moreButtonTooltip,
      iconSize: 22,
      onPressed: onMenuPressed,
    );
  }

  Widget _buildIcon(BuildContext context) {
    final tokens = context.mux;
    final IconData icon;
    final Color color;

    if (entry.isSymlink) {
      icon = Icons.link;
      color = tokens.accent;
    } else if (entry.isDirectory) {
      icon = Icons.folder;
      color = tokens.warn;
    } else {
      icon = _getFileIcon(entry.extension);
      color = tokens.t2;
    }

    return Icon(icon, color: color, size: 24);
  }

  String? _buildSubtitle() {
    final parts = <String>[];

    if (entry.permissionString != null) {
      parts.add(entry.permissionString!);
    }
    if (!entry.isDirectory && entry.size != null) {
      parts.add(entry.formattedSize);
    }
    if (entry.modifiedDateTime != null) {
      parts.add(DateFormat('yyyy-MM-dd').format(entry.modifiedDateTime!));
    }

    if (parts.isEmpty) return null;
    return parts.join('  ');
  }

  static IconData _getFileIcon(String extension) {
    return switch (extension) {
      'md' || 'txt' || 'log' || 'csv' => Icons.description,
      'dart' ||
      'py' ||
      'js' ||
      'ts' ||
      'go' ||
      'rs' ||
      'java' ||
      'c' ||
      'cpp' ||
      'h' ||
      'rb' ||
      'sh' ||
      'bash' ||
      'zsh' => Icons.code,
      'json' ||
      'yaml' ||
      'yml' ||
      'toml' ||
      'xml' ||
      'ini' ||
      'conf' ||
      'cfg' => Icons.settings,
      'jpg' ||
      'jpeg' ||
      'png' ||
      'gif' ||
      'svg' ||
      'webp' ||
      'bmp' ||
      'ico' => Icons.image,
      'mp4' || 'mov' || 'avi' || 'mkv' || 'webm' => Icons.movie,
      'mp3' || 'wav' || 'flac' || 'ogg' || 'aac' => Icons.audio_file,
      'pdf' => Icons.picture_as_pdf,
      'zip' || 'tar' || 'gz' || 'bz2' || 'xz' || '7z' || 'rar' => Icons.archive,
      _ => Icons.insert_drive_file,
    };
  }
}
