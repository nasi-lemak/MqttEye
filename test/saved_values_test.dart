// Saved values must survive whatever happens while they are being restored.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

MqttMessageRecord message(String topic, Object payload) => MqttMessageRecord(
  id: 1,
  topic: topic,
  payload: payload is Uint8List
      ? payload
      : Uint8List.fromList(utf8.encode('$payload')),
  qos: 0,
  retain: false,
  timestamp: DateTime(2026),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const count = 10000;
  late Directory dir;
  late SnapshotStore store;
  late SessionManager sessions;
  late ConnectionProfile profile;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    dir = await Directory.systemTemp.createTemp('mqtteye-saved');
    store = SnapshotStore(dir);
    profile = ConnectionProfile(id: 'p', host: 'h');
    await store.save('p', [
      for (var i = 0; i < count; i++)
        message('plant/line${i % 50}/sensor$i', '{"value":$i}'),
    ]);
    final profiles = ProfileStore(prefs, MemorySecretStore());
    await profiles.save(profile);
    sessions = SessionManager(
      profiles,
      AppSettings(prefs),
      transportFactory: FakeTransport.factory,
      snapshots: store,
    );
  });
  tearDown(() async {
    sessions.dispose();
    await dir.delete(recursive: true);
  });

  test('closing at once keeps them all', () async {
    sessions.sessionFor(profile);
    await sessions.close('p');
    expect(await store.load('p'), hasLength(count));
  });

  test('saving halfway keeps them all', () async {
    final s = sessions.sessionFor(profile);
    while (s.tree.topicCount < 100) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    expect(s.tree.topicCount, lessThan(count));
    await sessions.saveAll();
    expect(await store.load('p'), hasLength(count));
  });

  test('clearing halfway stays cleared', () async {
    final s = sessions.sessionFor(profile);
    while (s.tree.topicCount < 100) {
      await Future<void>.delayed(const Duration(milliseconds: 1));
    }
    s.clearData();
    await sessions.saveAll();
    expect(s.tree.topicCount, 0);
    expect(await store.load('p'), isEmpty);
  });

  test('looking at an old birth message renames nothing live', () {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    Uint8List birth(String one, String two) => SparkplugCodec.encode(
      timestamp: 1,
      seq: 0,
      metrics: [
        SparkplugMetric(name: one, alias: 1, datatype: 10, value: 1.0),
        SparkplugMetric(name: two, alias: 2, datatype: 10, value: 2.0),
      ],
    );
    Uint8List data() => SparkplugCodec.encode(
      timestamp: 1,
      seq: 1,
      metrics: [SparkplugMetric(alias: 1, datatype: 10, value: 80.0)],
    );
    s.ingest(message('spBv1.0/g/NBIRTH/e', birth('Pressure', 'Speed')));
    final old = message('spBv1.0/g/NBIRTH/e', birth('Speed', 'Pressure'));
    s.decodeLikeReceived(old);
    expect('${old.decoded.json}', contains('Speed'));
    s.ingest(message('spBv1.0/g/NDATA/e', data()));
    final live = '${s.tree.find('spBv1.0/g/NDATA/e')!.last!.decoded.json}';
    expect(live, contains('Pressure'));
    expect(live, isNot(contains('Speed')));
  });
}
