import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_muxpod/services/backup/backup_codec.dart';
import 'package:flutter_muxpod/services/backup/backup_contents.dart';
import 'package:flutter_test/flutter_test.dart';

const _codec = BackupCodec(kdf: BackupKdfParams(memoryKiB: 64, iterations: 1));

Matcher _fails(BackupError error) =>
    throwsA(isA<BackupException>().having((e) => e.error, 'error', error));

Uint8List _edit(Uint8List file, void Function(Map<String, dynamic>) change) {
  final json = jsonDecode(utf8.decode(file)) as Map<String, dynamic>;
  change(json);
  return utf8.encode(jsonEncode(json));
}

void main() {
  const secret = 'PRIVATE KEY hunter2 日本語';

  test('round trips and does not leave plain text in the file', () async {
    final file = await _codec.encrypt(secret, 'correct horse');

    expect(utf8.decode(file), isNot(contains('hunter2')));
    expect(await _codec.decrypt(file, 'correct horse'), secret);
  });

  test('uses a fresh salt and nonce for every file', () async {
    final a = jsonDecode(utf8.decode(await _codec.encrypt(secret, 'password')));
    final b = jsonDecode(utf8.decode(await _codec.encrypt(secret, 'password')));

    expect(a['kdf']['salt'], isNot(b['kdf']['salt']));
    expect(a['cipher']['nonce'], isNot(b['cipher']['nonce']));
  });

  test('default cost parameters work in a background isolate', () async {
    const codec = BackupCodec();
    final file = await codec.encrypt(secret, 'correct horse');

    expect(await codec.decrypt(file, 'correct horse'), secret);
  });

  test('rejects a wrong password and tampered data', () async {
    final file = await _codec.encrypt(secret, 'correct horse');

    expect(
      _codec.decrypt(file, 'wrong horse'),
      _fails(BackupError.wrongPassword),
    );
    final tampered = _edit(file, (json) {
      final data = base64Decode(json['data'] as String);
      data[0] ^= 1;
      json['data'] = base64Encode(data);
    });
    expect(
      _codec.decrypt(tampered, 'correct horse'),
      _fails(BackupError.wrongPassword),
    );
  });

  test('rejects foreign, newer and resource hungry files', () async {
    final file = await _codec.encrypt(secret, 'correct horse');

    expect(
      () => _codec.checkHeader(utf8.encode('not json')),
      _fails(BackupError.notABackup),
    );
    expect(
      () => _codec.checkHeader(Uint8List.fromList([0xff, 0xfe, 0x00])),
      _fails(BackupError.notABackup),
    );
    expect(
      () => _codec.checkHeader(_edit(file, (j) => j['version'] = 2)),
      _fails(BackupError.unsupportedVersion),
    );
    expect(
      () => _codec.checkHeader(
        _edit(file, (j) => j['kdf']['memory'] = 100000000),
      ),
      _fails(BackupError.notABackup),
    );
  });

  test('malformed payloads are rejected as a whole', () {
    for (final text in [
      '[]',
      '{}',
      '{"createdAt":"2026-01-01","preferences":{},"connections":[{"name":"x"}],'
          '"keys":[],"secrets":{},"unreadable":[]}',
    ]) {
      expect(
        () => BackupContents.decode(text),
        _fails(BackupError.notABackup),
        reason: text,
      );
    }
  });

  test('preference types survive encoding', () {
    final decoded = BackupContents.decode(
      BackupContents(
        createdAt: DateTime(2026),
        preferences: const {
          'settings_b': true,
          'settings_i': 3,
          'settings_d': 14.0,
          'settings_s': 'x',
          'settings_l': ['a', 'b'],
        },
      ).encode(),
    );

    expect(decoded.preferences['settings_i'], isA<int>());
    expect(decoded.preferences['settings_d'], isA<double>());
    expect(decoded.preferences['settings_l'], ['a', 'b']);
    expect(decoded.preferences['settings_b'], true);
  });
}
