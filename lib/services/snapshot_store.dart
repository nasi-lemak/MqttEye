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

  /// Saves the latest value of every topic, plus the full recent [history]
  /// of some topics (dashboard charts).
  Future<void> save(
    String profileId,
    Iterable<MqttMessageRecord> latest, {
    Map<String, List<MqttMessageRecord>> history = const {},
  }) async {
    final items = <Map<String, Object?>>[];
    final hist = <String, List<List<Object>>>{};
    var historyBytes = 0;
    for (final e in history.entries) {
      if (historyBytes >= maxHistoryBytes) break;
      final points = <List<Object>>[];
      for (final m in e.value) {
        if (m.size > maxHistoryPayloadBytes) continue;
        historyBytes += m.size + 16;
        points.add([
          m.timestamp.millisecondsSinceEpoch,
          base64Encode(m.payload),
          if (m.retain) 1,
        ]);
      }
      if (points.isNotEmpty) hist[e.key] = points;
    }
    var total = 0;
    for (final m in latest) {
      // An empty message is how a stored value is cleared, by anyone. There is
      // no value to bring back.
      if (m.size == 0) continue;
      // Its latest value is the last point of its history.
      if (hist.containsKey(m.topic) && m.size <= maxHistoryPayloadBytes) {
        continue;
      }
      if (items.length >= maxTopics || total >= maxTotalBytes) break;
      if (m.size > maxPayloadBytes) continue;
      total += m.size;
      items.add({
        't': m.topic,
        'p': base64Encode(m.payload),
        'q': m.qos,
        'r': m.retain,
        'ts': m.timestamp.millisecondsSinceEpoch,
        if (m.userProperties.isNotEmpty) 'up': m.userProperties,
        if (m.contentType != null) 'ct': m.contentType,
      });
    }
    final f = _file(profileId);
    try {
      await _dir.create(recursive: true);
      // Unique per save: overlapping saves must not share a temp file.
      final tmp = File(
        '${f.path}.${DateTime.now().microsecondsSinceEpoch}.tmp',
      );
      await tmp.writeAsString(
        jsonEncode({
          'v': 1,
          'messages': items,
          if (hist.isNotEmpty) 'history': hist,
        }),
      );
      await tmp.rename(f.path);
    } catch (e) {
      debugPrint('Snapshot save failed: $e');
    }
  }

  Future<List<MqttMessageRecord>> load(String profileId) async {
    final f = _file(profileId);
    if (!await f.exists()) return const [];
    try {
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      final list = j['messages'] as List;
      var id = 0;
      final history = j['history'] as Map<String, dynamic>? ?? const {};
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

  Future<void> delete(String profileId) async {
    final f = _file(profileId);
    if (await f.exists()) await f.delete();
  }

  /// Deletes the saved values of every connection not in [ids].
  Future<void> deleteExcept(Set<String> ids) async {
    if (!await _dir.exists()) return;
    final keep = {for (final id in ids) _file(id).path};
    await for (final e in _dir.list()) {
      if (e is File &&
          e.uri.pathSegments.last.startsWith('snapshot-') &&
          !keep.contains(e.path)) {
        await e.delete();
      }
    }
  }
}
