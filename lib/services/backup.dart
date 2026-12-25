import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import '../models/connection_profile.dart';
import '../l10n/l10n.dart';

/// Everything needed to move MqttEye to another phone, as one JSON file:
/// connections with their dashboards, names, alerts, decoders, checks,
/// responders and sequences, plus app settings. Passwords and keys are only
/// included encrypted with a passphrase (PBKDF2-SHA256 + AES-256-GCM).
class Backup {
  Backup._();

  static const format = 'mqtteye.backup';
  // OWASP's recommendation for this function. Older files name their own.
  static const iterations = 600000;

  /// More than this is a broken or hostile file that would keep the phone busy.
  static const _maxIterations = 5000000;

  static Future<String> create({
    required List<ConnectionProfile> profiles,
    required Map<String, Object> settings,
    String? passphrase,
    DateTime? now,
  }) async {
    final secrets = <String, Map<String, String>>{
      for (final p in profiles)
        if (p.secretsJson().values.any((v) => v.isNotEmpty))
          p.id: p.secretsJson(),
    };
    final hasPass = passphrase != null && passphrase.isNotEmpty;
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': 1,
      'created': (now ?? DateTime.now()).toIso8601String(),
      'profiles': [for (final p in profiles) p.toJson()],
      'settings': settings,
      if (hasPass && secrets.isNotEmpty)
        'secrets': await _encrypt(utf8.encode(jsonEncode(secrets)), passphrase),
    });
  }

  /// Parses a backup; throws [FormatException] when it isn't one.
  static BackupContents parse(String text) {
    final Object? j;
    try {
      j = jsonDecode(text);
    } on FormatException {
      throw FormatException(l10n.notAnMqtteyeBackup);
    }
    if (j is! Map || j['format'] != format) {
      throw FormatException(l10n.notAnMqtteyeBackup);
    }
    final version = j['version'];
    if (version is! int || version > 1) {
      throw FormatException(l10n.backupFromANewerVersionOf);
    }
    return BackupContents._(
      created: DateTime.tryParse('${j['created']}'),
      profiles: [
        for (final p in (j['profiles'] as List? ?? const []))
          if (p is Map<String, dynamic>) p,
      ],
      settings: j['settings'] is Map<String, dynamic>
          ? j['settings'] as Map<String, dynamic>
          : const {},
      secrets: j['secrets'] is Map<String, dynamic>
          ? j['secrets'] as Map<String, dynamic>
          : null,
    );
  }

  static Future<Map<String, String>> _encrypt(
    List<int> plain,
    String passphrase,
  ) async {
    final rand = Random.secure();
    final salt = List<int>.generate(16, (_) => rand.nextInt(256));
    final key = await _deriveKey(passphrase, salt);
    final box = await AesGcm.with256bits().encrypt(plain, secretKey: key);
    return {
      'kdf': 'pbkdf2-sha256',
      'iterations': '$iterations',
      'salt': base64Encode(salt),
      'nonce': base64Encode(box.nonce),
      'ciphertext': base64Encode(box.cipherText),
      'mac': base64Encode(box.mac.bytes),
    };
  }

  /// Key derivation runs in a background isolate so the UI stays smooth.
  static Future<SecretKey> _deriveKey(
    String passphrase,
    List<int> salt, {
    int rounds = iterations,
  }) async {
    if (rounds < 1 || rounds > _maxIterations) {
      throw const FormatException('Unexpected number of iterations');
    }
    final bytes = await Isolate.run(() async {
      final k = await Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: rounds,
        bits: 256,
      ).deriveKeyFromPassword(password: passphrase, nonce: salt);
      return Uint8List.fromList(await k.extractBytes());
    });
    return SecretKey(bytes);
  }
}

class BackupContents {
  BackupContents._({
    required this.created,
    required this.profiles,
    required this.settings,
    required this.secrets,
  });

  final DateTime? created;
  final List<Map<String, dynamic>> profiles;
  final Map<String, dynamic> settings;
  final Map<String, dynamic>? secrets;

  bool get hasSecrets => secrets != null;

  /// Decrypts the saved passwords and keys (profile id → secret fields).
  /// Throws [FormatException] for a wrong passphrase or damaged data.
  Future<Map<String, Map<String, dynamic>>> decryptSecrets(
    String passphrase,
  ) async {
    final s = secrets;
    if (s == null) return const {};
    try {
      final key = await Backup._deriveKey(
        passphrase,
        base64Decode('${s['salt']}'),
        rounds: int.parse('${s['iterations']}'),
      );
      final plain = await AesGcm.with256bits().decrypt(
        SecretBox(
          base64Decode('${s['ciphertext']}'),
          nonce: base64Decode('${s['nonce']}'),
          mac: Mac(base64Decode('${s['mac']}')),
        ),
        secretKey: key,
      );
      final j = jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
      return {
        for (final e in j.entries)
          if (e.value is Map<String, dynamic>)
            e.key: e.value as Map<String, dynamic>,
      };
    } on SecretBoxAuthenticationError {
      throw FormatException(l10n.wrongPassphrase);
    } catch (e) {
      if (e is FormatException) rethrow;
      throw FormatException(l10n.theEncryptedPartOfTheBackup);
    }
  }

  /// The connections, with secrets merged in when [secretsById] has them.
  List<ConnectionProfile> connections([
    Map<String, Map<String, dynamic>> secretsById = const {},
  ]) => [
    for (final p in profiles)
      ConnectionProfile.fromJson({...p, ...?secretsById['${p['id']}']}),
  ];
}
