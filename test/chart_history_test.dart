import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/snapshot_store.dart';

var _id = 0;
MqttMessageRecord rec(String topic, DateTime at, [String p = '1']) =>
    MqttMessageRecord(
      id: ++_id,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(p)),
      qos: 0,
      retain: false,
      timestamp: at,
    );

void main() {
  final t0 = DateTime(2026, 1, 1);

  test('dashboard topics keep a time-bounded long history', () {
    final tree = TopicTree(maxHistoryPerTopic: 5)
      ..setLongHistory({'chart'}, const Duration(hours: 1));
    for (var i = 0; i < 180; i++) {
      final at = t0.add(Duration(minutes: i));
      tree.add(rec('chart', at));
      tree.add(rec('other', at));
    }
    expect(tree.find('other')!.history.length, 5);
    // One hour at one per minute: 61 points (both ends inclusive).
    final h = tree.find('chart')!.history;
    expect(h.length, 61);
    expect(h.first.timestamp, t0.add(const Duration(minutes: 119)));

    // Dropping it from the dashboard trims back to the normal limit.
    tree.setLongHistory(const {}, const Duration(hours: 1));
    expect(tree.find('chart')!.history.length, 5);
  });

  test('keeps the normal amount even when old', () {
    final tree = TopicTree(maxHistoryPerTopic: 3)
      ..setLongHistory({'x'}, const Duration(minutes: 1));
    for (var i = 0; i < 10; i++) {
      tree.add(rec('x', t0.add(Duration(hours: i))));
    }
    expect(tree.find('x')!.history.length, 3);
  });

  test('history survives a restart through the snapshot', () async {
    final dir = await Directory.systemTemp.createTemp('mqtteye-hist');
    addTearDown(() => dir.delete(recursive: true));
    final store = SnapshotStore(dir);
    BrokerSession session() => BrokerSession(
      profile: ConnectionProfile(
        id: 'p1',
        host: 'h',
        dashboard: [DashboardTile(type: TileType.chart, topic: 'temp')],
      ),
      historyPerTopic: 10,
      chartHistory: const Duration(hours: 24),
    );

    final a = session();
    final now = DateTime.now();
    for (var i = 50; i > 0; i--) {
      a.ingest(rec('temp', now.subtract(Duration(minutes: i)), '$i'));
    }
    a.ingest(rec('other', now, 'x'));
    await store.save(
      'p1',
      a.latestValues.toList(),
      history: a.chartHistoryToSave,
    );
    a.dispose();

    final b = session();
    b.restore(await store.load('p1'));
    final h = b.tree.find('temp')!.history;
    expect(h.length, 50);
    expect(utf8.decode(h.first.payload), '50');
    expect(h.every((m) => m.restored), isTrue);
    expect(b.tree.find('other')!.history.single.restored, isTrue);
    b.dispose();
  });

  test('live data is not overwritten by older saved history', () {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('t', t0.add(const Duration(hours: 1)), 'live'));
    s.restore([rec('t', t0, 'old1'), rec('t', t0, 'old2'), rec('u', t0)]);
    expect(s.tree.find('t')!.history.single.payload, utf8.encode('live'));
    expect(s.tree.find('u')!.hasValue, isTrue);
    s.dispose();
  });
}
