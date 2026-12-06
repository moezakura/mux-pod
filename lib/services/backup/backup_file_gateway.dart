/// Lets the user choose where a backup file is saved to or read from.
library;

import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter_file_dialog/flutter_file_dialog.dart';

abstract class BackupFileGateway {
  /// Returns false if the user cancelled.
  Future<bool> save(String fileName, Uint8List bytes);

  /// Returns null if the user cancelled.
  Future<Uint8List?> pick();
}

class SystemBackupFileGateway implements BackupFileGateway {
  const SystemBackupFileGateway();

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    final path = await FlutterFileDialog.saveFile(
      params: SaveFileDialogParams(data: bytes, fileName: fileName),
    );
    return path != null;
  }

  @override
  Future<Uint8List?> pick() async {
    final file = await FilePicker.pickFile(type: FileType.any);
    return file == null ? null : await file.readAsBytes();
  }
}
