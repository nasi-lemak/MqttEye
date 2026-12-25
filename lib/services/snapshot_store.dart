import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/mqtt_message.dart';

/// Persists the latest value of every topic per connection, so the topic
/// tree and watch list are populated immediately after restarting the app.
class SnapshotStore {
  SnapshotStore(this._dir);

  final Directory _dir;
  Directory get dir => _dir;

  /// Saves and deletions run one after the other, in the order they were asked
  /// for: a slow save must not bring back what was deleted meanwhile.
  Future<void> _queue = Future.value();
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final done = _queue.then((_) => job());
    _queue = done.then((_) {}, onError: (Object _) {});
    return done;
  }

  /// Limits that keep snapshots small and quick to load.
  static const maxTopics = 20000;
  static const maxPayloadBytes = 64 * 1024;
  static const maxTotalBytes = 8 * 1024 * 1024;

  /// Chart history: small payloads only, bounded in total.
  static const maxHistoryPayloadBytes = 1024;
  static const maxHistoryBytes = 16 * 1024 * 1024;

  File _file(String profileId) => File(
    '${_dir.path}/snapshot-${profileId.replaceAll(RegExp(r'[^\w-]'), '_')}.json',
  );

  /// The history of dashboard topics is large and saved less often.
  File _historyFile(String profileId) =>
      File('${_file(profileId).path.replaceFirst('.json', '')}.history.json');

  /// Saves the latest value of every topic and, unless null, the full recent
  /// [history] of some topics (dashboard charts). Returns false when the
  /// device could not store it.
  Future<bool> save(
    String profileId,
    Iterable<MqttMessageRecord> latest, {
    Map<String, List<MqttMessageRecord>>? history = const {},
  }) async {
    final items = <Map<String, Object?>>[];
    var total = 0;
    for (final m in latest) {
      // An empty message is how a stored value is cleared, by anyone. There is
      // no value to bring back.
      if (m.size == 0) continue;
      if (items.length >= maxTopics || total >= maxTotalBytes) break;
      if (m.size > maxPayloadBytes) continue;
      total += m.size;
      items.add({
        't': m.topic,
        'p': _Bytes(m.payload),
        'q': m.qos,
        'r': m.retain,
        'ts': m.timestamp.millisecondsSinceEpoch,
        if (m.userProperties.isNotEmpty) 'up': m.userProperties,
        if (m.contentType != null) 'ct': m.contentType,
      });
    }
    final hist = history == null ? null : _historyItems(history);
    return _inTurn(() => _save(profileId, items, hist));
  }

  Future<bool> _save(
    String profileId,
    List<Map<String, Object?>> items,
    Map<String, List<List<Object>>>? hist,
  ) async {
    try {
      await _dir.create(recursive: true);
      await _write(_file(profileId), {'v': 1, 'messages': items});
      if (hist != null) {
        final f = _historyFile(profileId);
        if (hist.isNotEmpty) {
          await _write(f, {'v': 1, 'history': hist});
        } else if (await f.exists()) {
          await f.delete();
        }
      }
      return true;
    } catch (e) {
      debugPrint('Snapshot save failed: $e');
      return false;
    }
  }

  static Map<String, List<List<Object>>> _historyItems(
    Map<String, List<MqttMessageRecord>> history,
  ) {
    final hist = <String, List<List<Object>>>{};
    var bytes = 0;
    for (final e in history.entries) {
      if (bytes >= maxHistoryBytes) break;
      final points = <List<Object>>[];
      for (final m in e.value) {
        if (m.size > maxHistoryPayloadBytes) continue;
        bytes += m.size + 16;
        points.add([
          m.timestamp.millisecondsSinceEpoch,
          _Bytes(m.payload),
          if (m.retain) 1,
        ]);
      }
      if (points.isNotEmpty) hist[e.key] = points;
    }
    return hist;
  }

  /// Payloads in [data] are [_Bytes]; they are packed in another isolate, so that
  /// the screen doesn't stutter.
  static Future<void> _write(File f, Map<String, Object?> data) async {
    // Unique per save: overlapping saves must not share a temp file.
    final tmp = '${f.path}.${DateTime.now().microsecondsSinceEpoch}.tmp';
    try {
      await compute(_encode, (tmp, data));
      await File(tmp).rename(f.path);
    } catch (_) {
      // On a full disk, a half-written file would only make it worse.
      try {
        await File(tmp).delete();
      } on FileSystemException {
        // Never created.
      }
      rethrow;
    }
  }

  static void _encode((String, Map<String, Object?>) job) {
    final (path, data) = job;
    File(path).writeAsStringSync(
      jsonEncode(data, toEncodable: (o) => base64Encode((o as _Bytes).data)),
    );
  }

  Future<List<MqttMessageRecord>> load(String profileId) async {
    final f = _file(profileId);
    if (!await f.exists()) return const [];
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final list = j['messages'] as List;
      var id = 0;
      // Earlier versions kept both in one file.
      final history =
          await _loadHistory(profileId) ??
          j['history'] as Map<String, dynamic>? ??
          const {};
      final newest = {
        for (final e in history.entries)
          if (e.value case final List l when l.isNotEmpty)
            e.key: (l.last as List).first,
      };
      return [
        for (final e in history.entries)
          for (final p in (e.value as List).cast<List>())
            MqttMessageRecord(
              id: --id,
              topic: e.key,
              payload: Uint8List.fromList(base64Decode(p[1] as String)),
              qos: 0,
              retain: p.length > 2,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                (p[0] as num).toInt(),
              ),
              restored: true,
            ),
        for (final e in list.cast<Map<String, dynamic>>())
          // Its latest value may be the last point of its history.
          if (newest[e['t']] != e['ts'])
            MqttMessageRecord(
              id: --id, // negative ids never clash with live messages
              topic: e['t'] as String,
              payload: Uint8List.fromList(base64Decode(e['p'] as String)),
              qos: (e['q'] as num?)?.toInt() ?? 0,
              retain: e['r'] as bool? ?? false,
              timestamp: DateTime.fromMillisecondsSinceEpoch(
                (e['ts'] as num).toInt(),
              ),
              userProperties:
                  (e['up'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
                  const {},
              contentType: e['ct'] as String?,
              restored: true,
            ),
      ];
    } catch (e) {
      debugPrint('Snapshot load failed: $e');
      return const [];
    }
  }

  Future<Map<String, dynamic>?> _loadHistory(String profileId) async {
    final f = _historyFile(profileId);
    if (!await f.exists()) return null;
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return j['history'] as Map<String, dynamic>;
    } catch (e) {
      debugPrint('Saved history not read: $e');
      return null;
    }
  }

  Future<void> delete(String profileId) => _inTurn(() => _delete(profileId));

  Future<void> _delete(String profileId) async {
    for (final f in [_file(profileId), _historyFile(profileId)]) {
      if (await f.exists()) await f.delete();
    }
  }

  /// Deletes the saved values of every connection not in [ids].
  Future<void> deleteExcept(Set<String> ids) =>
      _inTurn(() => _deleteExcept(ids));

  Future<void> _deleteExcept(Set<String> ids) async {
    if (!await _dir.exists()) return;
    final keep = {
      for (final id in ids) ...[_file(id).path, _historyFile(id).path],
    };
    await for (final e in _dir.list()) {
      if (e is File &&
          e.uri.pathSegments.last.startsWith('snapshot-') &&
          !keep.contains(e.path)) {
        await e.delete();
      }
    }
  }
}

/// A payload to be written as Base64. A plain list would become numbers.
class _Bytes {
  const _Bytes(this.data);
  final Uint8List data;
}
