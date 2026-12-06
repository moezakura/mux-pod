/// The decrypted payload of a backup file.
library;

import 'dart:convert';

import 'backup_codec.dart';

class BackupContents {
  const BackupContents({
    required this.createdAt,
    this.preferences = const {},
    this.connections = const [],
    this.keys = const [],
    this.secrets = const {},
    this.unreadable = const [],
  });

  final DateTime createdAt;

  /// SharedPreferences entries (bool / int / double / String / String list).
  final Map<String, Object> preferences;

  /// Stored connection records, kept as raw JSON so nothing is lost.
  final List<Map<String, dynamic>> connections;

  /// SSH key metadata records.
  final List<Map<String, dynamic>> keys;

  /// Secure storage entries: passwords, private keys, passphrases, host keys.
  final Map<String, String> secrets;

  /// Secure storage keys that existed but could not be decrypted on export.
  final List<String> unreadable;

  String encode() => jsonEncode({
    'createdAt': createdAt.toIso8601String(),
    'preferences': {
      for (final entry in preferences.entries)
        entry.key: {'t': _typeOf(entry.value), 'v': entry.value},
    },
    'connections': connections,
    'keys': keys,
    'secrets': secrets,
    'unreadable': unreadable,
  });

  /// Throws [BackupException] on anything malformed, so that an import either
  /// starts from a fully valid payload or writes nothing.
  factory BackupContents.decode(String text) {
    try {
      final json = jsonDecode(text) as Map<String, dynamic>;
      return BackupContents(
        createdAt: DateTime.parse(json['createdAt'] as String),
        preferences: {
          for (final entry in (json['preferences'] as Map).entries)
            entry.key as String: _valueOf(entry.value as Map),
        },
        connections: _records(json['connections'], const ['id']),
        keys: _records(json['keys'], const ['id', 'name', 'type', 'createdAt']),
        secrets: Map<String, String>.from(json['secrets'] as Map),
        unreadable: List<String>.from(json['unreadable'] as List),
      );
    } on TypeError {
      throw const BackupException(BackupError.notABackup);
    } on FormatException {
      throw const BackupException(BackupError.notABackup);
    }
  }

  static List<Map<String, dynamic>> _records(
    Object? list,
    List<String> requiredStrings,
  ) => [
    for (final item in list as List)
      if (item is Map<String, dynamic> &&
          requiredStrings.every((field) => item[field] is String))
        item
      else
        throw const FormatException('invalid record'),
  ];

  static String _typeOf(Object value) => switch (value) {
    bool _ => 'b',
    int _ => 'i',
    double _ => 'd',
    String _ => 's',
    _ => 'l',
  };

  static Object _valueOf(Map<dynamic, dynamic> tagged) {
    final value = tagged['v'];
    return switch (tagged['t']) {
      'b' => value as bool,
      'i' => value as int,
      'd' => (value as num).toDouble(),
      's' => value as String,
      'l' => List<String>.from(value as List),
      _ => throw const FormatException('unknown preference type'),
    };
  }
}
