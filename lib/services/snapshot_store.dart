import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import '../models/mqtt_message.dart';

/// Persists the latest value of every topic per connection, so the topic
/// tree and watch list are populated immediately after restarting the app.
class SnapshotStore {
  SnapshotStore(this._dir);

  final Directory _dir;

  /// Limits that keep snapshots small and quick to load.
  static const maxTopics = 20000;
  static const maxPayloadBytes = 64 * 1024;
  static const maxTotalBytes = 8 * 1024 * 1024;

  File _file(String profileId) => File(
    '${_dir.path}/snapshot-${profileId.replaceAll(RegExp(r'[^\w-]'), '_')}.json',
  );

  Future<void> save(
    String profileId,
    Iterable<MqttMessageRecord> latest,
  ) async {
    final items = <Map<String, Object?>>[];
    var total = 0;
    for (final m in latest) {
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
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(jsonEncode({'v': 1, 'messages': items}));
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
      return [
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
}
