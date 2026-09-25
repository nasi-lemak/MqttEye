import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

void main() {
  late Directory dir;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('mqtteye-snap');
    FakeTransport.created.clear();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('latest topic values survive an app restart', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs);
    final store = ProfileStore(prefs, MemorySecretStore());
    final profile = ConnectionProfile(host: 'h');
    await store.save(profile);

    // First run: receive values, then save.
    var manager = SessionManager(
      store,
      settings,
      transportFactory: FakeTransport.factory,
      snapshots: SnapshotStore(dir),
    );
    var s = manager.sessionFor(profile);
    await s.connect();
    final t = FakeTransport.created.single;
    t.deliver('plant/line1/speed', '12.5', retain: true);
    t.deliver('plant/line1/speed', '13.0', retain: true);
    t.deliver('plant/line2/state', '{"running": true}');
    await Future<void>.delayed(Duration.zero);
    await manager.saveAll();
    manager.dispose();

    // Second run: values are back before connecting, marked as restored.
    manager = SessionManager(
      store,
      settings,
      transportFactory: FakeTransport.factory,
      snapshots: SnapshotStore(dir),
    );
    s = manager.sessionFor(profile);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    final speed = s.tree.find('plant/line1/speed')!.last!;
    expect(utf8.decode(speed.payload), '13.0');
    expect(speed.retain, isTrue);
    expect(speed.restored, isTrue);
    expect(s.tree.topicCount, 2);
    expect(s.stats.messagesIn, 0);

    // Deleting the connection removes its snapshot.
    await manager.forget(profile.id);
    expect(await SnapshotStore(dir).load(profile.id), isEmpty);
    manager.dispose();
  });

  test('oversized payloads are skipped', () async {
    final store = SnapshotStore(dir);
    final now = DateTime.now();
    MqttMessageRecord rec(String t, int size) => MqttMessageRecord(
      id: 1,
      topic: t,
      payload: Uint8List(size),
      qos: 0,
      retain: true,
      timestamp: now,
    );
    await store.save('p', [
      rec('small', 10),
      rec('huge', SnapshotStore.maxPayloadBytes + 1),
    ]);
    final loaded = await store.load('p');
    expect(loaded.map((m) => m.topic), ['small']);
    expect(loaded.single.restored, isTrue);
  });
}
