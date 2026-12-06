import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_muxpod/l10n/app_localizations.dart';
import 'package:flutter_muxpod/providers/connection_provider.dart';
import 'package:flutter_muxpod/screens/settings/sections/import_export_section.dart';
import 'package:flutter_muxpod/screens/settings/settings_screen.dart';
import 'package:flutter_muxpod/services/backup/backup_codec.dart';
import 'package:flutter_muxpod/services/backup/backup_file_gateway.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'test_helpers.dart';

class _MemoryGateway implements BackupFileGateway {
  Uint8List? file;
  String? name;

  @override
  Future<bool> save(String fileName, Uint8List bytes) async {
    name = fileName;
    file = bytes;
    return true;
  }

  @override
  Future<Uint8List?> pick() async => file;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() => SecureStorageService.setTestValues(null));

  testWidgets('exports with a password and imports with the same one', (
    tester,
  ) async {
    final gateway = _MemoryGateway();
    // Reloading settings re-applies the screen orientation.
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async => null,
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    SharedPreferences.setMockInitialValues({'settings_dark_mode': false});
    SecureStorageService.setTestValues({
      'connections': jsonEncode([
        {
          'id': 'c1',
          'name': 'Server',
          'host': 'host.example',
          'username': 'user',
          'storageSchemaVersion': 2,
          'createdAt': '2026-01-01T00:00:00.000',
        },
      ]),
      'password_c1': 'pw1',
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final container = ProviderContainer(
      overrides: [
        backupFileGatewayProvider.overrideWithValue(gateway),
        backupCodecProvider.overrideWithValue(
          const BackupCodec(
            kdf: BackupKdfParams(memoryKiB: 64, iterations: 1),
            useIsolate: false,
          ),
        ),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await openCategory(tester, 'Import/Export');

    // Export: a short or mismatched password is refused.
    await tester.tap(find.text('Export settings'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'short');
    await tester.enterText(fields.at(1), 'other');
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters'), findsOneWidget);
    expect(find.text('Passwords do not match'), findsOneWidget);
    expect(gateway.file, isNull);

    await tester.enterText(fields.at(0), 'correct horse');
    await tester.enterText(fields.at(1), 'correct horse');
    await tester.tap(find.widgetWithText(FilledButton, 'Export'));
    await tester.pumpAndSettle();
    expect(gateway.name, endsWith('.muxpod'));
    expect(utf8.decode(gateway.file!), isNot(contains('host.example')));
    expect(find.textContaining('Exported. Connections: 1'), findsOneWidget);

    // Import onto an empty install.
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({});
    await container.read(connectionsProvider.notifier).reload();
    expect(container.read(connectionsProvider).connections, isEmpty);
    ScaffoldMessenger.of(
      tester.element(find.text('Import settings')),
    ).removeCurrentSnackBar();

    await tester.tap(find.text('Import settings'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'wrong password');
    await tester.tap(find.widgetWithText(FilledButton, 'Open'));
    await tester.pumpAndSettle();
    expect(find.text('Wrong password, or the file is damaged'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'correct horse');
    await tester.tap(find.widgetWithText(FilledButton, 'Open'));
    await tester.pumpAndSettle();
    expect(find.text('Import this backup?'), findsOneWidget);
    expect(container.read(connectionsProvider).connections, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Import'));
    await tester.pumpAndSettle();

    expect(
      container.read(connectionsProvider).connections.single.name,
      'Server',
    );
    expect(await SecureStorageService().getPassword('c1'), 'pw1');
    expect(find.textContaining('Imported. Connections: 1'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
