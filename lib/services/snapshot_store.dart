import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../core/slices.dart';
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
    final values = <MqttMessageRecord>[];
    var total = 0;
    for (final m in latest) {
      // An empty message is how a stored value is cleared, by anyone. There is
      // no value to bring back.
      if (m.size == 0) continue;
      if (values.length >= maxTopics || total >= maxTotalBytes) break;
      if (m.size > maxPayloadBytes) continue;
      total += m.size;
      values.add(m);
    }
    return _inTurn(() => _save(profileId, values, history));
  }

  Future<bool> _save(
    String profileId,
    List<MqttMessageRecord> values,
    Map<String, List<MqttMessageRecord>>? history,
  ) async {
    try {
      await _dir.create(recursive: true);
      await _write(_file(profileId), _valuesJson(values));
      if (history != null) {
        final f = _historyFile(profileId);
        if (history.values.any((l) => l.any(_inHistory))) {
          await _write(f, _historyJson(history));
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

  static bool _inHistory(MqttMessageRecord m) =>
      m.size <= maxHistoryPayloadBytes;

  static Iterable<String> _valuesJson(List<MqttMessageRecord> values) sync* {
    yield '{"v":1,"messages":[';
    var first = true;
    for (final m in values) {
      if (!first) yield ',';
      first = false;
      yield jsonEncode({
        't': m.topic,
        'p': base64Encode(m.payload),
        'q': m.qos,
        'r': m.retain,
        'ts': m.timestamp.millisecondsSinceEpoch,
        if (m.userProperties.isNotEmpty) 'up': m.userProperties,
        if (m.contentType != null) 'ct': m.contentType,
      });
    }
    yield ']}';
  }

  static Iterable<String> _historyJson(
    Map<String, List<MqttMessageRecord>> history,
  ) sync* {
    yield '{"v":1,"history":{';
    var bytes = 0;
    var firstTopic = true;
    for (final e in history.entries) {
      if (bytes >= maxHistoryBytes) break;
      if (!e.value.any(_inHistory)) continue;
      yield '${firstTopic ? '' : ','}${jsonEncode(e.key)}:[';
      firstTopic = false;
      var first = true;
      for (final m in e.value.where(_inHistory)) {
        bytes += m.size + 16;
        yield '${first ? '' : ','}[${m.timestamp.millisecondsSinceEpoch},'
            '"${base64Encode(m.payload)}"${m.retain ? ',1' : ''}]';
        first = false;
      }
      yield ']';
    }
    yield '}}';
  }

  /// Writes [parts] a slice at a time, so that the screen doesn't stutter.
  /// Handing it all to another isolate would copy it first, in one go.
  static Future<void> _write(File f, Iterable<String> parts) async {
    // Unique per save: overlapping saves must not share a temp file.
    final tmp = File('${f.path}.${DateTime.now().microsecondsSinceEpoch}.tmp');
    try {
      final out = await tmp.open(mode: FileMode.writeOnly);
      try {
        final slices = Slices();
        var text = StringBuffer();
        for (final p in parts) {
          text.write(p);
          if (slices.due || text.length > 256 * 1024) {
            await out.writeFrom(utf8.encode(text.toString()));
            text = StringBuffer();
            await slices.pause();
          }
        }
        await out.writeFrom(utf8.encode(text.toString()));
      } finally {
        await out.close();
      }
      await tmp.rename(f.path);
    } catch (_) {
      // On a full disk, a half-written file would only make it worse.
      try {
        await tmp.delete();
      } on FileSystemException {
        // Never created.
      }
      rethrow;
    }
  }

  /// Read and unpacked in another isolate; its result is handed over without
  /// being copied.
  Future<List<MqttMessageRecord>> load(String profileId) async {
    final dir = _dir.path;
    if (!await _file(profileId).exists()) return const [];
    return Isolate.run(() => SnapshotStore(Directory(dir))._load(profileId));
  }

  Future<List<MqttMessageRecord>> _load(String profileId) async {
    final f = _file(profileId);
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
