import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';

import '../core/formatters.dart';
import '../core/topic_matcher.dart';
import '../models/mqtt_message.dart';

/// A saved picture of the broker's state: the value of every topic at one
/// moment, to compare against later ("what changed since?").
class BrokerSnapshot {
  BrokerSnapshot({
    required this.name,
    required this.created,
    required this.filter,
    required this.values,
    this.file,
  });

  final String name;
  final DateTime created;
  final String filter;

  /// Topic → payload.
  final Map<String, Uint8List> values;
  final File? file;

  /// Captures the latest value of every topic matching [filter].
  factory BrokerSnapshot.capture(
    String name,
    Iterable<MqttMessageRecord> latest, {
    String filter = '#',
    bool retainedOnly = false,
  }) => BrokerSnapshot(
    name: name,
    created: DateTime.now(),
    filter: filter,
    values: {
      for (final m in latest)
        if ((!retainedOnly || m.retain) &&
            TopicMatcher.matches(filter, m.topic))
          m.topic: m.payload,
    },
  );

  Map<String, Object?> toJson() => {
    'format': 'mqtteye.baseline',
    'version': 1,
    'name': name,
    'created': created.toIso8601String(),
    'filter': filter,
    'values': {for (final e in values.entries) e.key: base64Encode(e.value)},
  };

  static BrokerSnapshot fromJson(Map<String, dynamic> j, {File? file}) =>
      BrokerSnapshot(
        name: j['name'] as String? ?? '',
        created: DateTime.parse(j['created'] as String),
        filter: j['filter'] as String? ?? '#',
        values: {
          for (final e in (j['values'] as Map<String, dynamic>).entries)
            e.key: Uint8List.fromList(base64Decode(e.value as String)),
        },
        file: file,
      );
}

/// Differences between a [BrokerSnapshot] and the current values.
class BaselineDiff {
  BaselineDiff(this.changed, this.added, this.removed, this.unchanged);

  final List<String> changed;
  final List<String> added;
  final List<String> removed;
  final int unchanged;

  bool get isEmpty => changed.isEmpty && added.isEmpty && removed.isEmpty;

  /// Compares [before] with the [now] values of topics in [filter].
  static BaselineDiff compare(
    Map<String, Uint8List> before,
    Map<String, Uint8List> now,
  ) {
    final changed = <String>[], added = <String>[], removed = <String>[];
    var same = 0;
    for (final e in now.entries) {
      final old = before[e.key];
      if (old == null) {
        added.add(e.key);
      } else if (listEquals(old, e.value)) {
        same++;
      } else {
        changed.add(e.key);
      }
    }
    for (final t in before.keys) {
      if (!now.containsKey(t)) removed.add(t);
    }
    return BaselineDiff(changed..sort(), added..sort(), removed..sort(), same);
  }
}

/// Baselines per connection, as JSON files.
class BaselineStore {
  BaselineStore(this.dir);
  final Directory dir;

  Directory _dirFor(String profileId) =>
      Directory('${dir.path}/${profileId.replaceAll(RegExp(r'[^\w-]'), '_')}');

  Future<BrokerSnapshot> save(String profileId, BrokerSnapshot b) async {
    final d = _dirFor(profileId);
    await d.create(recursive: true);
    final f = File(
      '${d.path}/${Fmt.fileStamp(b.created)}-${b.created.millisecond.toString().padLeft(3, '0')}.json',
    );
    // Thousands of values: not while the screen waits.
    await Isolate.run(() => f.writeAsStringSync(jsonEncode(b.toJson())));
    return BrokerSnapshot(
      name: b.name,
      created: b.created,
      filter: b.filter,
      values: b.values,
      file: f,
    );
  }

  /// Newest first.
  Future<List<BrokerSnapshot>> list(String profileId) async {
    final d = _dirFor(profileId);
    if (!await d.exists()) return [];
    return Isolate.run(() => _read(d));
  }

  static Future<List<BrokerSnapshot>> _read(Directory d) async {
    final out = <BrokerSnapshot>[];
    await for (final e in d.list()) {
      if (e is! File || !e.path.endsWith('.json')) continue;
      try {
        out.add(
          BrokerSnapshot.fromJson(
            jsonDecode(await e.readAsString()) as Map<String, dynamic>,
            file: e,
          ),
        );
      } catch (err) {
        debugPrint('Unreadable baseline ${e.path}: $err');
      }
    }
    out.sort((a, b) => b.created.compareTo(a.created));
    return out;
  }

  Future<void> delete(BrokerSnapshot b) async => b.file?.delete();

  /// Deletes every snapshot of a connection.
  Future<void> deleteAll(String profileId) async {
    final d = _dirFor(profileId);
    if (await d.exists()) await d.delete(recursive: true);
  }

  /// Deletes the snapshots of every connection not in [ids].
  Future<void> deleteExcept(Set<String> ids) async {
    if (!await dir.exists()) return;
    final keep = {for (final id in ids) _dirFor(id).path};
    await for (final e in dir.list()) {
      if (e is Directory && !keep.contains(e.path)) {
        await e.delete(recursive: true);
      }
    }
  }
}
