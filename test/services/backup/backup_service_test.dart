import 'dart:convert';

import 'package:flutter_muxpod/services/backup/backup_contents.dart';
import 'package:flutter_muxpod/services/backup/backup_service.dart';
import 'package:flutter_muxpod/services/keychain/secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _connection(String id, {String name = 'Server'}) => {
  'id': id,
  'name': name,
  'host': 'host.example',
  'username': 'user',
  'createdAt': '2026-01-01T00:00:00.000',
};

Map<String, dynamic> _key(String id) => {
  'id': id,
  'name': 'Key $id',
  'type': 'ed25519',
  'createdAt': '2026-01-01T00:00:00.000',
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final secure = SecureStorageService();

  Future<List<String>> connectionNames() async => [
    for (final c
        in jsonDecode((await secure.readValue('connections'))!) as List)
      c['name'] as String,
  ];

  tearDown(() {
    SecureStorageService.setTestValues(null);
    SecureStorageService.setTestThrowKeys(null);
  });

  Future<BackupContents> collectSource() async {
    SharedPreferences.setMockInitialValues({
      'settings_font_size': 18.0,
      'settings_dark_mode': false,
      'custom_key_rows_v1': '[["esc"]]',
      'ssh_keys_meta': jsonEncode([_key('k1')]),
      'active_sessions': '[]',
      'flutter_unrelated': 'x',
    });
    SecureStorageService.setTestValues({
      'connections': jsonEncode([_connection('c1'), _connection('c2')]),
      'password_c1': 'pw1',
      'proxy_password_c2_1': 'jump',
      'privatekey_k1': 'PEM',
      'passphrase_k1': 'phrase',
    });
    await secure.saveHostKeyFingerprint(
      'host.example',
      22,
      'ssh-ed25519',
      'F1',
    );
    final contents = await BackupService().collect();
    // Same path an export file takes.
    return BackupContents.decode(contents.encode());
  }

  test('collects connections, keys, secrets and settings', () async {
    final backup = await collectSource();

    expect(backup.connections.map((c) => c['id']), ['c1', 'c2']);
    expect(backup.keys.single['id'], 'k1');
    expect(backup.secrets, {
      'password_c1': 'pw1',
      'proxy_password_c2_1': 'jump',
      'privatekey_k1': 'PEM',
      'passphrase_k1': 'phrase',
      'hostkey_host.example_22_ssh-ed25519': 'F1',
    });
    expect(backup.preferences.keys, {
      'settings_font_size',
      'settings_dark_mode',
      'custom_key_rows_v1',
    });
  });

  test('restores everything onto an empty install', () async {
    final backup = await collectSource();
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({});

    await BackupService().restore(backup);

    final again = await BackupService().collect();
    expect(again.connections, backup.connections);
    expect(again.keys, backup.keys);
    expect(again.secrets, backup.secrets);
    expect(again.preferences, backup.preferences);
  });

  test('merges records and replaces settings', () async {
    final backup = await collectSource();
    SharedPreferences.setMockInitialValues({
      'settings_keep_screen_on': false,
      'ssh_keys_meta': jsonEncode([_key('local')]),
      'active_sessions': 'history',
    });
    SecureStorageService.setTestValues({
      'connections': jsonEncode([
        _connection('local', name: 'Local'),
        _connection('c2', name: 'Old'),
      ]),
      'password_local': 'keep',
      // Not in the backup, so it must not stay attached to the imported host.
      'password_c2': 'stale',
      'privatekey_local': 'LOCAL PEM',
    });
    await secure.saveHostKeyFingerprint(
      'host.example',
      22,
      'ssh-ed25519',
      'NEW',
    );

    await BackupService().restore(backup);

    expect(await connectionNames(), ['Local', 'Server', 'Server']);
    expect(await secure.getPassword('local'), 'keep');
    expect(await secure.getPassword('c1'), 'pw1');
    expect(await secure.getPassword('c2'), isNull);
    expect(await secure.getPrivateKey('local'), 'LOCAL PEM');
    expect(await secure.getPrivateKey('k1'), 'PEM');
    expect(
      await secure.getHostKeyFingerprint('host.example', 22, 'ssh-ed25519'),
      'NEW',
    );
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getDouble('settings_font_size'), 18.0);
    expect(prefs.containsKey('settings_keep_screen_on'), isFalse);
    expect(prefs.getString('active_sessions'), 'history');
    expect(
      (jsonDecode(prefs.getString('ssh_keys_meta')!) as List).map(
        (k) => k['id'],
      ),
      ['local', 'k1'],
    );
  });

  test('a secret that could not be exported is not deleted', () async {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({
      'connections': jsonEncode([_connection('c1')]),
      'password_c1': 'unreadable',
    });
    SecureStorageService.setTestThrowKeys({'password_c1'});
    final backup = await BackupService().collect();
    expect(backup.unreadable, ['password_c1']);

    SecureStorageService.setTestThrowKeys(null);
    await BackupService().restore(backup);

    expect(await secure.getPassword('c1'), 'unreadable');
  });

  test('ignores entries that do not belong to imported records', () async {
    SharedPreferences.setMockInitialValues({});
    SecureStorageService.setTestValues({'password_other': 'mine'});

    await BackupService().restore(
      BackupContents(
        createdAt: DateTime(2026),
        secrets: const {'password_other': 'theirs', 'connections': 'junk'},
        preferences: const {'active_sessions': 'junk'},
      ),
    );

    expect(await secure.getPassword('other'), 'mine');
    expect(await secure.readValue('connections'), '[]');
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('active_sessions'), isFalse);
  });

  test('a backup without button data keeps the local layout', () async {
    SharedPreferences.setMockInitialValues({'custom_key_rows_v1': 'mine'});
    SecureStorageService.setTestValues({});

    await BackupService().restore(BackupContents(createdAt: DateTime(2026)));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('custom_key_rows_v1'), 'mine');
  });
}
