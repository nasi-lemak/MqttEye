import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/foreign_import.dart';
import '../core/redactor.dart';
import '../models/connection_profile.dart';
import '../l10n/l10n.dart';

/// Key/value storage for secrets (passwords, private keys).
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureSecretStore implements SecretStore {
  const SecureSecretStore();
  // Otherwise the plugin deletes an entry it can't read on Android, and the
  // password is gone without a word.
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: false),
  );

  @override
  Future<String?> read(String key) => _storage.read(key: key);
  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class MemorySecretStore implements SecretStore {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// Persists connection profiles. Non-secret fields go to shared_preferences,
/// secrets go to the platform keychain / keystore.
class ProfileStore extends ChangeNotifier {
  ProfileStore(this._prefs, this._secrets);

  static const _key = 'profiles.v1';

  /// Where a list that can't be read at all is put aside.
  static const _brokenKey = 'profiles.v1.unreadable';

  /// Ids of connections that have something in the secure storage.
  static const _withSecretsKey = 'profiles.withSecrets';

  final SharedPreferences _prefs;
  final SecretStore _secrets;
  final List<ConnectionProfile> _profiles = [];

  List<ConnectionProfile> get profiles => List.unmodifiable(_profiles);

  ConnectionProfile? byId(String id) {
    for (final p in _profiles) {
      if (p.id == id) return p;
    }
    return null;
  }

  /// False when some saved connection could not be read.
  bool get loadedCompletely => _complete;
  bool _complete = false;

  /// Saved connections that could not be read. They are written back
  /// unchanged, so that a later version may be able to.
  int get unreadableProfiles => _kept.length + (_listBroken ? 1 : 0);
  final List<Object?> _kept = [];
  bool _listBroken = false;

  /// Connections whose password or keys could not be read from the device's
  /// secure storage.
  Set<String> get unreadableSecrets => _unreadable;
  final Set<String> _unreadable = {};

  Future<void> load() async {
    _profiles.clear();
    _unreadable.clear();
    _kept.clear();
    _listBroken = _prefs.containsKey(_brokenKey);
    _complete = !_listBroken;
    final raw = _prefs.getString(_key);
    if (raw != null) {
      List list = const [];
      try {
        list = jsonDecode(raw) as List;
      } catch (e) {
        _complete = false;
        _listBroken = true;
        await _prefs.setString(_brokenKey, raw);
        debugPrint('Failed to load profiles: $e');
      }
      // One unreadable entry must not drop the ones after it (they would be
      // lost on the next save).
      for (final item in list) {
        try {
          final p = ConnectionProfile.fromJson(item as Map<String, dynamic>);
          await _loadSecrets(p);
          _profiles.add(p);
        } catch (e) {
          _complete = false;
          _kept.add(item);
          debugPrint('Skipping unreadable profile: $e');
        }
      }
    }
    notifyListeners();
  }

  Future<void> _loadSecrets(ConnectionProfile p) async {
    try {
      final s = await _secrets.read('secret.${p.id}');
      if (s != null) {
        p.applySecrets(jsonDecode(s) as Map<String, dynamic>);
        await _noteSecrets(p.id, _hasSecrets(p));
      } else if (_withSecrets.contains(p.id)) {
        // Lost, for example on a phone set up from a backup of another one.
        _unreadable.add(p.id);
      }
    } catch (e) {
      _unreadable.add(p.id);
      debugPrint('Failed to read secrets for ${p.id}: $e');
    }
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _key,
      jsonEncode([for (final p in _profiles) p.toJson(), ..._kept]),
    );
  }

  Set<String> get _withSecrets => {...?_prefs.getStringList(_withSecretsKey)};

  Future<void> _noteSecrets(String id, bool has) async {
    final ids = _withSecrets;
    if (has ? ids.add(id) : ids.remove(id)) {
      await _prefs.setStringList(_withSecretsKey, [...ids]);
    }
  }

  static bool _hasSecrets(ConnectionProfile p) =>
      p.secretsJson().values.any((v) => v.isNotEmpty);

  /// Inserts or replaces [profile]. Returns false when the device refused to
  /// store its password or keys; they then last until the app is closed.
  Future<bool> save(ConnectionProfile profile) async {
    final i = _profiles.indexWhere((p) => p.id == profile.id);
    if (i >= 0) {
      _profiles[i] = profile;
    } else {
      _profiles.add(profile);
    }
    notifyListeners();
    await _persist();
    try {
      await _secrets.write(
        'secret.${profile.id}',
        jsonEncode(profile.secretsJson()),
      );
      _unreadable.remove(profile.id);
      await _noteSecrets(profile.id, _hasSecrets(profile));
      return true;
    } catch (e) {
      debugPrint('Failed to store secrets: $e');
      // Nothing was lost when there was nothing to store.
      return !_hasSecrets(profile);
    }
  }

  /// Persists changes made in place to an existing profile (e.g. pinned
  /// topics or subscriptions) without touching secrets.
  Future<void> touch(ConnectionProfile profile) async {
    notifyListeners();
    await _persist();
  }

  Future<void> delete(String id) async {
    _profiles.removeWhere((p) => p.id == id);
    notifyListeners();
    await _persist();
    await _secrets.delete('secret.$id');
    await _noteSecrets(id, false);
  }

  /// Deletes what [unreadableProfiles] counts.
  Future<void> discardUnreadable() async {
    _kept.clear();
    _listBroken = false;
    _complete = true;
    await _prefs.remove(_brokenKey);
    notifyListeners();
    await _persist();
  }

  /// Puts back [p] from a backup. What the backup lacks is kept: passwords and
  /// keys when [withSecrets] is false, and a protection switched on since.
  Future<void> restore(ConnectionProfile p, {required bool withSecrets}) async {
    if (byId(p.id) case final now?) {
      if (!withSecrets) p.applySecrets(now.secretsJson());
      p
        ..readOnly = p.readOnly || now.readOnly
        ..production = p.production || now.production;
    }
    await save(p);
  }

  /// Moves a profile; [newIndex] is the position after removal.
  Future<void> reorder(int oldIndex, int newIndex) async {
    final p = _profiles.removeAt(oldIndex);
    _profiles.insert(newIndex, p);
    notifyListeners();
    await _persist();
  }

  /// Serializes profiles for sharing, without secrets; see [_shareable].
  String exportJson(Iterable<ConnectionProfile> profiles) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': 'mqtteye.profiles',
        'version': 1,
        'profiles': profiles.map(_shareable).toList(),
      });

  /// A connection for other people: no passwords and keys, and none in the
  /// texts of saved messages, sequences, replies and the last will either.
  static Map<String, dynamic> _shareable(ConnectionProfile p) {
    final redactor = Redactor(
      const RedactionOptions(kinds: {Sensitive.secrets}),
    );
    final c = p.copy();
    c.will.payload = redactor.payloadText(c.will.topic, c.will.payload);
    for (final t in c.templates) {
      // Hex and Base64 are bytes, not something to search.
      if (t.encoding > 1) continue;
      t.payload = redactor.payloadText(t.topic, t.payload);
    }
    for (final s in c.sequences) {
      for (final step in s.steps) {
        step.payload = redactor.payloadText(step.topic, step.payload);
      }
    }
    for (final r in c.responders) {
      r.replyPayload = redactor.payloadText(r.replyTopic, r.replyPayload);
    }
    return c.toJson();
  }

  /// Largest payload that still scans reliably from a phone screen.
  static const qrMaxLength = 1800;

  /// Compact single-profile export for QR codes (never includes secrets).
  /// Drops the least important data if it doesn't fit; [dropped] lists what
  /// was left out.
  String exportForQr(ConnectionProfile p, {List<String>? dropped}) {
    final j = _shareable(p)
      ..remove('id')
      ..remove('lastConnected');
    String encode() => jsonEncode({
      'format': 'mqtteye.profiles',
      'profiles': [j],
    });
    var out = encode();
    for (final (key, label) in [
      ('templates', l10n.savedMessages),
      ('dashboard', l10n.dashboard2),
      ('clientCertPem', l10n.clientCertificate),
      ('caCertPem', l10n.caCertificate),
    ]) {
      if (out.length <= qrMaxLength) break;
      final v = j[key];
      if (v == null || (v is String && v.isEmpty) || (v is List && v.isEmpty)) {
        continue;
      }
      j.remove(key);
      dropped?.add(label);
      out = encode();
    }
    return out;
  }

  /// Imports profiles from [json]; each imported profile gets a new id.
  /// Returns the number of profiles imported.
  Future<int> importJson(String json) async => (await import(json)).count;

  /// Imports MqttEye exports, MQTT Explorer settings or MQTTX exports.
  Future<ImportSummary> import(String json) async {
    final decoded = jsonDecode(json);
    final foreign = ForeignImport.tryParse(decoded);
    if (foreign != null) {
      for (final p in foreign.profiles) {
        await save(p);
      }
      return ImportSummary(
        foreign.profiles.length,
        source: foreign.source,
        notes: foreign.notes,
      );
    }
    final List list;
    if (decoded is Map && decoded['profiles'] is List) {
      list = decoded['profiles'] as List;
    } else if (decoded is List) {
      list = decoded;
    } else if (decoded is Map) {
      list = [decoded];
    } else {
      throw FormatException(l10n.unrecognizedProfileFormat);
    }
    var n = 0;
    var repliesOff = false;
    for (final item in list) {
      if (item is! Map<String, dynamic>) continue;
      final p = ConnectionProfile.fromJson(item).copy(newIdentity: true)
        ..name = item['name'] as String? ?? l10n.imported;
      // Someone else's file must not make this app publish by itself.
      for (final r in p.responders) {
        if (r.enabled) repliesOff = true;
        r.enabled = false;
      }
      await save(p);
      n++;
    }
    return ImportSummary(
      n,
      notes: [if (repliesOff) l10n.importedRepliesAreOff],
    );
  }
}

/// Outcome of [ProfileStore.import].
class ImportSummary {
  const ImportSummary(
    this.count, {
    this.source = 'MqttEye',
    this.notes = const [],
  });
  final int count;
  final String source;
  final List<String> notes;
}
