/// Password encryption for backup files.
///
/// The file is a small JSON envelope around the payload: the key is derived
/// from the password with Argon2id and the payload is sealed with AES-256-GCM.
library;

import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

enum BackupError { notABackup, unsupportedVersion, wrongPassword }

class BackupException implements Exception {
  const BackupException(this.error);

  final BackupError error;

  @override
  String toString() => 'BackupException(${error.name})';
}

/// Argon2id cost parameters. They are stored in the file, so they can be raised
/// later without breaking older backups.
class BackupKdfParams {
  const BackupKdfParams({
    this.memoryKiB = 32768,
    this.iterations = 3,
    this.parallelism = 1,
  });

  final int memoryKiB;
  final int iterations;
  final int parallelism;

  /// Upper bounds accepted from a file, so a crafted one cannot exhaust the
  /// device.
  bool get isWithinLimits =>
      memoryKiB >= 8 * parallelism &&
      memoryKiB <= 262144 &&
      iterations >= 1 &&
      iterations <= 10 &&
      parallelism >= 1 &&
      parallelism <= 4;
}

class BackupCodec {
  const BackupCodec({
    this.kdf = const BackupKdfParams(),
    this.useIsolate = true,
  });

  static const String format = 'muxpod-backup';
  static const int version = 1;
  static const int minPasswordLength = 8;
  static const int maxFileBytes = 10 * 1024 * 1024;

  /// Cost used for new files.
  final BackupKdfParams kdf;

  /// Derive keys off the UI thread. Widget tests turn this off.
  final bool useIsolate;

  static final List<int> _aad = utf8.encode('$format:$version');

  Future<Uint8List> encrypt(String plainText, String password) async {
    final random = Random.secure();
    final salt = List<int>.generate(16, (_) => random.nextInt(256));
    final key = await _deriveKey(password, salt, kdf);
    final box = await AesGcm.with256bits().encrypt(
      utf8.encode(plainText),
      secretKey: SecretKey(key),
      aad: _aad,
    );
    return utf8.encode(
      jsonEncode({
        'format': format,
        'version': version,
        'kdf': {
          'name': 'argon2id',
          'memory': kdf.memoryKiB,
          'iterations': kdf.iterations,
          'parallelism': kdf.parallelism,
          'salt': base64Encode(salt),
        },
        'cipher': {
          'name': 'aes-256-gcm',
          'nonce': base64Encode(box.nonce),
          'mac': base64Encode(box.mac.bytes),
        },
        'data': base64Encode(box.cipherText),
      }),
    );
  }

  /// Throws [BackupException] if [bytes] is not a backup this version reads.
  /// Lets the caller reject a wrong file before asking for a password.
  void checkHeader(Uint8List bytes) => _parse(bytes);

  Future<String> decrypt(Uint8List bytes, String password) async {
    final envelope = _parse(bytes);
    final key = await _deriveKey(password, envelope.salt, envelope.kdf);
    try {
      final clear = await AesGcm.with256bits().decrypt(
        envelope.box,
        secretKey: SecretKey(key),
        aad: _aad,
      );
      return utf8.decode(clear);
    } on SecretBoxAuthenticationError {
      throw const BackupException(BackupError.wrongPassword);
    }
  }

  ({BackupKdfParams kdf, List<int> salt, SecretBox box}) _parse(
    Uint8List bytes,
  ) {
    const notABackup = BackupException(BackupError.notABackup);
    if (bytes.length > maxFileBytes) throw notABackup;
    final Object? json;
    try {
      json = jsonDecode(utf8.decode(bytes));
    } on FormatException {
      throw notABackup;
    }
    if (json is! Map || json['format'] != format) throw notABackup;
    if (json['version'] != version) {
      throw const BackupException(BackupError.unsupportedVersion);
    }
    try {
      final kdfJson = json['kdf'] as Map;
      final cipher = json['cipher'] as Map;
      if (kdfJson['name'] != 'argon2id' || cipher['name'] != 'aes-256-gcm') {
        throw const BackupException(BackupError.unsupportedVersion);
      }
      final params = BackupKdfParams(
        memoryKiB: kdfJson['memory'] as int,
        iterations: kdfJson['iterations'] as int,
        parallelism: kdfJson['parallelism'] as int,
      );
      final salt = base64Decode(kdfJson['salt'] as String);
      final nonce = base64Decode(cipher['nonce'] as String);
      final mac = base64Decode(cipher['mac'] as String);
      if (!params.isWithinLimits ||
          salt.length < 16 ||
          nonce.length != 12 ||
          mac.length != 16) {
        throw notABackup;
      }
      return (
        kdf: params,
        salt: salt,
        box: SecretBox(
          base64Decode(json['data'] as String),
          nonce: nonce,
          mac: Mac(mac),
        ),
      );
    } on TypeError {
      throw notABackup;
    } on FormatException {
      throw notABackup;
    }
  }

  Future<List<int>> _deriveKey(
    String password,
    List<int> salt,
    BackupKdfParams params,
  ) {
    final secret = utf8.encode(password);
    return useIsolate
        ? Isolate.run(() => _argon2id(secret, salt, params))
        : _argon2id(secret, salt, params);
  }

  static Future<List<int>> _argon2id(
    List<int> secret,
    List<int> salt,
    BackupKdfParams params,
  ) async {
    final key = await Argon2id(
      memory: params.memoryKiB,
      iterations: params.iterations,
      parallelism: params.parallelism,
      hashLength: 32,
    ).deriveKey(secretKey: SecretKey(secret), nonce: salt);
    return key.extractBytes();
  }
}
