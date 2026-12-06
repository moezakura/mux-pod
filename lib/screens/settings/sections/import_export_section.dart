import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../../l10n/l10n_ext.dart';
import '../../../providers/connection_provider.dart';
import '../../../providers/custom_keys_provider.dart';
import '../../../providers/key_provider.dart';
import '../../../providers/settings_provider.dart';
import '../../../services/backup/backup_codec.dart';
import '../../../services/backup/backup_contents.dart';
import '../../../services/backup/backup_file_gateway.dart';
import '../../../services/backup/backup_service.dart';
import '../pickers/backup_password_dialog.dart';
import '../search/settings_search_item.dart';
import '../settings_category.dart';

final backupCodecProvider = Provider<BackupCodec>((ref) => const BackupCodec());

final backupFileGatewayProvider = Provider<BackupFileGateway>(
  (ref) => const SystemBackupFileGateway(),
);

/// Import/Export category: encrypted backup of the whole configuration.
class ImportExportSection extends ConsumerWidget {
  const ImportExportSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ListTile(
          leading: const Icon(Icons.upload_file),
          title: Text(l10n.backupExportTitle),
          subtitle: Text(l10n.backupExportSubtitle),
          onTap: () => _export(context, ref),
        ),
        ListTile(
          leading: const Icon(Icons.file_download),
          title: Text(l10n.backupImportTitle),
          subtitle: Text(l10n.backupImportSubtitle),
          onTap: () => _import(context, ref),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final codec = ref.read(backupCodecProvider);
    final gateway = ref.read(backupFileGatewayProvider);

    final password = await _askPassword(context, isNewPassword: true);
    if (password == null || !context.mounted) return;

    try {
      final (contents, bytes) = await _withProgress(context, () async {
        final contents = await BackupService().collect();
        return (contents, await codec.encrypt(contents.encode(), password));
      });
      final stamp = DateFormat('yyyyMMdd-HHmm').format(contents.createdAt);
      if (!await gateway.save('muxpod-backup-$stamp.muxpod', bytes)) return;

      final skipped = contents.unreadable.length;
      _show(
        messenger,
        [
          l10n.backupExported(
            contents.connections.length,
            contents.keys.length,
          ),
          if (skipped > 0) l10n.backupUnreadableSecrets(skipped),
        ].join('\n'),
      );
    } catch (e) {
      _show(messenger, l10n.backupExportFailed('$e'));
    }
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final codec = ref.read(backupCodecProvider);
    final gateway = ref.read(backupFileGatewayProvider);

    try {
      final bytes = await gateway.pick();
      if (bytes == null) return;
      codec.checkHeader(bytes);

      BackupContents? contents;
      String? error;
      while (contents == null) {
        if (!context.mounted) return;
        final password = await _askPassword(
          context,
          isNewPassword: false,
          errorText: error,
        );
        if (password == null || !context.mounted) return;
        try {
          contents = await _withProgress(
            context,
            () async =>
                BackupContents.decode(await codec.decrypt(bytes, password)),
          );
        } on BackupException catch (e) {
          if (e.error != BackupError.wrongPassword) rethrow;
          error = l10n.backupWrongPassword;
        }
      }

      if (!context.mounted || !await _confirm(context, contents)) return;
      if (!context.mounted) return;

      // Take the notifiers now: the widget may be gone once restoring is done.
      final settings = ref.read(settingsProvider.notifier);
      final customKeys = ref.read(customKeysProvider.notifier);
      final keys = ref.read(keysProvider.notifier);
      final connections = ref.read(connectionsProvider.notifier);
      final restored = contents;
      await _withProgress(context, () async {
        try {
          await BackupService().restore(restored);
        } finally {
          // Even after a partial failure, show what is actually stored.
          await settings.reload();
          await customKeys.reload();
          await keys.reload();
          await connections.reload();
        }
      });
      _show(
        messenger,
        l10n.backupImported(restored.connections.length, restored.keys.length),
      );
    } on BackupException catch (e) {
      _show(messenger, _describe(l10n, e.error));
    } catch (e) {
      _show(messenger, l10n.backupImportFailed('$e'));
    }
  }

  static String _describe(AppLocalizations l10n, BackupError error) =>
      switch (error) {
        BackupError.notABackup => l10n.backupNotABackup,
        BackupError.unsupportedVersion => l10n.backupUnsupportedVersion,
        BackupError.wrongPassword => l10n.backupWrongPassword,
      };

  static void _show(ScaffoldMessengerState messenger, String message) {
    if (messenger.mounted) {
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  static Future<String?> _askPassword(
    BuildContext context, {
    required bool isNewPassword,
    String? errorText,
  }) => showDialog<String>(
    context: context,
    builder: (_) => BackupPasswordDialog(
      isNewPassword: isNewPassword,
      errorText: errorText,
    ),
  );

  static Future<bool> _confirm(
    BuildContext context,
    BackupContents contents,
  ) async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.backupConfirmImportTitle),
        content: SingleChildScrollView(
          child: Text(
            l10n.backupConfirmImportMessage(
              contents.connections.length,
              contents.keys.length,
              DateFormat('yyyy-MM-dd HH:mm').format(contents.createdAt),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(l10n.connCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(l10n.backupImportAction),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  /// Runs [work] behind a blocking spinner.
  static Future<T> _withProgress<T>(
    BuildContext context,
    Future<T> Function() work,
  ) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final route = DialogRoute<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: Center(child: CircularProgressIndicator()),
      ),
    );
    unawaited(navigator.push(route));
    try {
      return await work();
    } finally {
      navigator.removeRoute(route);
    }
  }
}

/// Search entries of the Import/Export category.
final List<SettingsSearchItem> importExportSearchDescriptors = [
  SettingsSearchItem(
    category: SettingsCategory.importExport,
    orderInCategory: 0,
    id: 'backupExport',
    title: (l10n) => l10n.backupExportTitle,
    description: (l10n) => l10n.backupExportSubtitle,
    icon: Icons.upload_file,
  ),
  SettingsSearchItem(
    category: SettingsCategory.importExport,
    orderInCategory: 1,
    id: 'backupImport',
    title: (l10n) => l10n.backupImportTitle,
    description: (l10n) => l10n.backupImportSubtitle,
    icon: Icons.file_download,
  ),
];
