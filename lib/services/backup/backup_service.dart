/// Collects everything the app stores into [BackupContents] and writes it back.
library;

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../connection/proxy_config.dart';
import '../keychain/secure_storage.dart';
import 'backup_contents.dart';

class BackupService {
  BackupService({SecureStorageService? secure})
    : _secure = secure ?? SecureStorageService();

  final SecureStorageService _secure;

  /// Secure storage key of the connection list.
  static const String connectionsKey = 'connections';

  /// SharedPreferences key of the SSH key metadata.
  static const String keyMetaKey = 'ssh_keys_meta';

  static const String _settingsPrefix = 'settings_';
  static const String _customKeysPrefix = 'custom_key';
  static const String _updaterAutoCheckKey = 'updater_auto_check';

  /// Preferences that are configuration. History and caches are left out.
  static bool isBackedUpPreference(String key) =>
      key.startsWith(_settingsPrefix) ||
      key.startsWith(_customKeysPrefix) ||
      key == _updaterAutoCheckKey;

  Future<BackupContents> collect() async {
    final prefs = await SharedPreferences.getInstance();
    final connections = await _readConnections(prefs);
    final keys = _decodeRecords(prefs.getString(keyMetaKey));

    final secrets = <String, String>{};
    final unreadable = <String>[];
    Future<void> read(String key) async {
      try {
        final value = await _secure.readValue(key);
        if (value != null) secrets[key] = value;
      } on PlatformException {
        unreadable.add(key);
      }
    }

    for (final id in _ids(connections)) {
      for (final key in _connectionSecretKeys(id)) {
        await read(key);
      }
    }
    for (final id in _ids(keys)) {
      await read('privatekey_$id');
      await read('passphrase_$id');
    }
    for (final key in await _secure.hostKeyEntryNames()) {
      await read(key);
    }

    return BackupContents(
      createdAt: DateTime.now(),
      preferences: {
        for (final key in prefs.getKeys())
          if (isBackedUpPreference(key)) key: _copy(prefs.get(key)!),
      },
      connections: connections,
      keys: keys,
      secrets: secrets,
      unreadable: unreadable,
    );
  }

  /// Merges [backup] into this device.
  ///
  /// Connections and keys with the same ID are overwritten and all others are
  /// kept. App settings and custom buttons are replaced. A host key already
  /// trusted here is not changed.
  Future<void> restore(BackupContents backup) async {
    final prefs = await SharedPreferences.getInstance();
    // Read what is already here first: if that fails, nothing has been written.
    final connections = _merge(
      await _readConnections(prefs),
      backup.connections,
    );
    final keys = _merge(
      _decodeRecords(prefs.getString(keyMetaKey)),
      backup.keys,
    );

    // Only entries belonging to the imported records are touched, whatever else
    // the file may claim.
    for (final id in _ids(backup.connections)) {
      for (final key in _connectionSecretKeys(id)) {
        await _restoreSecret(backup, key);
      }
    }
    for (final id in _ids(backup.keys)) {
      final privateKey = backup.secrets['privatekey_$id'];
      if (privateKey == null) continue;
      await _secure.savePrivateKey(id, privateKey);
      await _restoreSecret(backup, 'passphrase_$id');
    }
    for (final entry in backup.secrets.entries) {
      await _secure.addHostKeyEntry(entry.key, entry.value);
    }

    await _secure.writeValue(connectionsKey, jsonEncode(connections));
    await prefs.setString(keyMetaKey, jsonEncode(keys));
    await _restorePreferences(prefs, backup.preferences);
  }

  Future<void> _restoreSecret(BackupContents backup, String key) async {
    final value = backup.secrets[key];
    if (value != null) {
      await _secure.writeValue(key, value);
    } else if (!backup.unreadable.contains(key)) {
      // Not set in the backup: a leftover must not be sent to the imported host.
      await _secure.deleteValue(key);
    }
  }

  Future<void> _restorePreferences(
    SharedPreferences prefs,
    Map<String, Object> values,
  ) async {
    // A backup without any custom button data leaves the local layout alone.
    final hasCustomKeys = values.keys.any(
      (k) => k.startsWith(_customKeysPrefix),
    );
    for (final key in prefs.getKeys().toList()) {
      if (!values.containsKey(key) &&
          (key.startsWith(_settingsPrefix) ||
              (hasCustomKeys && key.startsWith(_customKeysPrefix)))) {
        await prefs.remove(key);
      }
    }
    for (final entry in values.entries) {
      if (!isBackedUpPreference(entry.key)) continue;
      switch (entry.value) {
        case final bool v:
          await prefs.setBool(entry.key, v);
        case final int v:
          await prefs.setInt(entry.key, v);
        case final double v:
          await prefs.setDouble(entry.key, v);
        case final String v:
          await prefs.setString(entry.key, v);
        case final List<String> v:
          await prefs.setStringList(entry.key, v);
      }
    }
  }

  Future<List<Map<String, dynamic>>> _readConnections(
    SharedPreferences prefs,
  ) async => _decodeRecords(
    await _secure.readValue(connectionsKey) ?? prefs.getString(connectionsKey),
  );

  static List<Map<String, dynamic>> _decodeRecords(String? json) => json == null
      ? []
      : (jsonDecode(json) as List).whereType<Map<String, dynamic>>().toList();

  static Iterable<String> _ids(List<Map<String, dynamic>> records) =>
      records.map((r) => r['id']).whereType<String>();

  static List<String> _connectionSecretKeys(String id) => [
    'password_$id',
    for (var hop = 0; hop < maxProxyHops; hop++) 'proxy_password_${id}_$hop',
  ];

  static List<Map<String, dynamic>> _merge(
    List<Map<String, dynamic>> current,
    List<Map<String, dynamic>> incoming,
  ) {
    final byId = {for (final r in incoming) r['id']: r};
    final currentIds = current.map((r) => r['id']).toSet();
    return [
      for (final r in current) byId[r['id']] ?? r,
      for (final r in incoming)
        if (!currentIds.contains(r['id'])) r,
    ];
  }

  static Object _copy(Object value) =>
      value is List ? List<String>.from(value) : value;
}
