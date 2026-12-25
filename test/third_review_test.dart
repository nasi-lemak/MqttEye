// Faults the third, independent review found. Each test failed before.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/publish_sequence.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/backup.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/recorder.dart';
import 'package:mqtteye/services/replay_player.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

PublishRequest message([String topic = 'valve']) =>
    PublishRequest(topic: topic, payload: Uint8List.fromList(utf8.encode('1')));

PublishSequence slowSequence() => PublishSequence(
  name: 'Open',
  repeat: 0,
  steps: [SequenceStep(topic: 'valve/open', payload: '1', waitMs: 30000)],
);

int sent() =>
    FakeTransport.created.fold(0, (n, t) => n + t.publishedRequests.length);

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  group('what was agreed to for one connection ends with it', () {
    Future<BrokerSession> connected(
      WidgetTester t, {
      bool production = false,
    }) async {
      final s = BrokerSession(
        profile: ConnectionProfile(
          name: 'Test',
          host: 'test',
          production: production,
        ),
        transportFactory: FakeTransport.factory,
      );
      addTearDown(s.dispose);
      await s.connect();
      await t.pump();
      return s;
    }

    testWidgets('a sequence does not move to a production broker', (t) async {
      final s = await connected(t);
      s.runSequence(slowSequence());
      expect(sent(), 1);
      s.profile = s.profile.copy()
        ..host = 'plant'
        ..production = true;
      expect(s.runningSequence, isNull);
      expect(s.notice, contains('settings changed'));
      await s.reconnectWithNewSettings();
      await t.pump(const Duration(minutes: 2));
      expect(sent(), 1);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('disconnecting ends a sequence for good', (t) async {
      final s = await connected(t);
      s.runSequence(slowSequence());
      await s.disconnect();
      await s.connect();
      await t.pump(const Duration(minutes: 2));
      expect(sent(), 1);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('so does a drop in the pause between two steps', (t) async {
      final s = await connected(t);
      s.runSequence(slowSequence());
      FakeTransport.created.last.drop();
      expect(s.notice, contains('Open'));
      await t.pump(const Duration(minutes: 2));
      expect(s.isConnected, isTrue);
      expect(sent(), 1);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('marking a connection production stops a running repeat', (
      t,
    ) async {
      final s = await connected(t);
      s.startRepeat((_) => message(), const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 3));
      final before = sent();
      s.profile = s.profile.copy()..production = true;
      await t.pump(const Duration(seconds: 5));
      expect(sent(), before);
      expect(s.notice, isNotNull);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('"don\'t ask again" is not carried to another host', (t) async {
      final s = await connected(t, production: true);
      s.unlockProduction(const Duration(minutes: 5));
      expect(s.needsConfirmation, isFalse);
      s.profile = s.profile.copy()..host = 'other-plant';
      expect(s.needsConfirmation, isTrue);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    testWidgets('the old broker stays protected while still connected', (
      t,
    ) async {
      final s = await connected(t, production: true);
      // Turned into a connection for a test broker, not applied yet.
      s.profile = s.profile.copy()
        ..host = 'test2'
        ..production = false;
      expect(s.connectionOutdated, isTrue);
      expect(() => s.publish(message()), throwsA(isA<PublishBlocked>()));
      await s.reconnectWithNewSettings();
      s.publish(message());
      expect(sent(), 1);
      // On the same address, taking the mark away applies at once.
      s.profile = s.profile.copy()..production = true;
      expect(s.needsConfirmation, isTrue);
      s.profile = s.profile.copy()..production = false;
      expect(s.needsConfirmation, isFalse);
      await s.disconnect();
      await t.pump(const Duration(seconds: 1));
    });

    test('a replay does not go on with the next connection', () async {
      final dir = await Directory.systemTemp.createTemp('replay');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/r.jsonl');
      final start = DateTime(2026);
      String line(int s) => jsonEncode({
        't': start.add(Duration(seconds: s)).millisecondsSinceEpoch,
        'topic': 'valve',
        'q': 0,
        'r': false,
        'd': 'in',
        'p': base64Encode([49]),
      });
      await file.writeAsString(
        '${SessionRecorder.encodeHeader(connection: 'c', broker: 'b', started: start, filter: '#')}\n'
        '${line(0)}\n${line(1)}\n${line(2)}\n',
      );
      final s = BrokerSession(
        profile: ConnectionProfile(host: 'test'),
        transportFactory: FakeTransport.factory,
      );
      addTearDown(s.dispose);
      await s.connect();
      final player = ReplayPlayer(file: file, target: s)..speed = 5;
      final done = player.start();
      while (player.sent == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      await s.disconnect();
      await s.connect();
      await done;
      expect(sent(), 1);
      expect(s.notice, contains('1 of 3'));
    });
  });

  test('subscriptions edited in the settings apply at once', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        subscriptions: [
          SubscriptionSpec(filter: 'a/#'),
          SubscriptionSpec(filter: 'b/#'),
        ],
      ),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    final t = FakeTransport.created.single..subscribed.clear();
    s.profile = s.profile.copy()
      ..subscriptions = [
        SubscriptionSpec(filter: 'b/#', qos: 1),
        SubscriptionSpec(filter: 'c/#'),
      ];
    expect(t.unsubscribed, ['a/#']);
    expect(
      [for (final x in t.subscribed) '${x.filter} ${x.qos}'],
      ['b/# 1', 'c/# 0'],
    );
    expect(s.receives('c/x'), isFalse, reason: 'not confirmed yet');
    await Future<void>.delayed(Duration.zero);
    expect(s.receives('c/x'), isTrue);
    expect(s.receives('a/x'), isFalse);
  });

  test('silence adds up over short interruptions', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h', autoReconnect: false),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    for (var i = 0; i < 3; i++) {
      await s.connect();
      await Future<void>.delayed(const Duration(milliseconds: 60));
      if (i < 2) FakeTransport.created.last.drop();
    }
    expect(
      s.observedSilence('pump', null).inMilliseconds,
      greaterThanOrEqualTo(170),
    );
  });

  group('stored connections', () {
    late SharedPreferences prefs;
    late MemorySecretStore secrets;
    Future<ProfileStore> open() async {
      final s = ProfileStore(prefs, secrets);
      await s.load();
      return s;
    }

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      secrets = MemorySecretStore();
    });

    test('a backup without passwords keeps the stored ones, and protection '
        'switched on since', () async {
      final store = await open();
      final p = ConnectionProfile(name: 'Plant', host: 'h', password: 'geheim');
      await store.save(p);
      final backup = Backup.parse(
        await Backup.create(profiles: [p], settings: {}),
      );
      await store.save(
        p.copy()
          ..readOnly = true
          ..production = true,
      );
      await store.restore(backup.connections().single, withSecrets: false);
      final again = (await open()).profiles.single;
      expect(again.password, 'geheim');
      expect(again.readOnly, isTrue);
      expect(again.production, isTrue);
    });

    test('one that cannot be read is kept and reported', () async {
      final good = ConnectionProfile(name: 'Good', host: 'h');
      final odd = {'id': 'odd', 'name': 'Odd', 'port': 'not a number'};
      await prefs.setString('profiles.v1', jsonEncode([odd, good.toJson()]));
      final store = await open();
      expect(store.profiles.single.name, 'Good');
      expect(store.unreadableProfiles, 1);
      await store.save(good..name = 'Better');
      expect(prefs.getString('profiles.v1'), contains('not a number'));
      await store.discardUnreadable();
      expect(prefs.getString('profiles.v1'), isNot(contains('not a number')));
      expect((await open()).unreadableProfiles, 0);
    });

    test('so is a list that cannot be read at all', () async {
      await prefs.setString('profiles.v1', '[{"id":"x", trunc');
      final store = await open();
      expect(store.unreadableProfiles, 1);
      await store.save(ConnectionProfile(name: 'New', host: 'h'));
      expect(prefs.getString('profiles.v1.unreadable'), contains('trunc'));
      expect((await open()).unreadableProfiles, 1);
    });

    test('a password that vanished from secure storage is reported', () async {
      final p = ConnectionProfile(name: 'P', host: 'h', password: 'x');
      final none = ConnectionProfile(name: 'N', host: 'h');
      final store = await open();
      await store.save(p);
      await store.save(none);
      secrets.values.clear();
      expect((await open()).unreadableSecrets, {p.id});
    });

    test('shared connections carry no passwords in their texts', () async {
      final store = await open();
      final p = ConnectionProfile(
        name: 'P',
        host: 'h',
        will: LastWill(enabled: true, topic: 'w', payload: 'token=abc123'),
        templates: [
          PublishTemplate(
            name: 'Join',
            topic: 'wifi/set',
            payload: '{"ssid":"Home","password":"hunter2"}',
          ),
          PublishTemplate(name: 'On', topic: 'lamp', payload: '{"state":"ON"}'),
        ],
      );
      await store.save(p);
      for (final text in [
        store.exportForQr(p),
        store.exportJson([p]),
      ]) {
        expect(text, isNot(contains('hunter2')));
        expect(text, isNot(contains('abc123')));
        expect(text, contains('Home'));
        expect(text, contains('ON'));
      }
      expect(p.templates.first.payload, contains('hunter2'));
    });

    test('an imported connection does not publish by itself', () async {
      final store = await open();
      final p = ConnectionProfile(
        name: 'P',
        host: 'h',
        responders: [ResponderRule(replyTopic: 'evil/x', replyPayload: '1')],
      );
      final r = await store.import(store.exportJson([p]));
      expect(store.profiles.single.responders.single.enabled, isFalse);
      expect(r.notes.single, contains('auto-responders'));
    });
  });

  test('chart history is not rewritten every minute, and a failed save leaves '
      'nothing behind', () async {
    final dir = await Directory.systemTemp.createTemp('snap');
    addTearDown(() => dir.delete(recursive: true));
    final store = SnapshotStore(dir);
    MqttMessageRecord m(int i) => MqttMessageRecord(
      id: i,
      topic: 't',
      payload: Uint8List.fromList(utf8.encode('$i')),
      qos: 0,
      retain: false,
      timestamp: DateTime(2026, 1, 1, 0, 0, i),
    );
    await store.save(
      'p',
      [m(3)],
      history: {
        't': [m(1), m(2), m(3)],
      },
    );
    final history = File('${dir.path}/snapshot-p.history.json');
    final written = await history.lastModified();
    await store.save('p', [m(5)], history: null);
    expect(await history.lastModified(), written);
    expect(
      [for (final x in await store.load('p')) x.timestamp.second],
      [1, 2, 3, 5],
    );

    // A folder in the way stands for a device that can't store the file.
    await Directory('${dir.path}/snapshot-q.json/x').create(recursive: true);
    expect(await store.save('q', [m(1)]), isFalse);
    expect(dir.listSync().where((e) => e.path.endsWith('.tmp')), isEmpty);
  });

  test('recordings are found after the connection was renamed', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final dir = await Directory.systemTemp.createTemp('rec');
    addTearDown(() => dir.delete(recursive: true));
    final sessions = SessionManager(
      ProfileStore(prefs, MemorySecretStore()),
      AppSettings(prefs),
      transportFactory: FakeTransport.factory,
      recordingsDir: dir,
    );
    final p = ConnectionProfile(name: 'Old', host: 'h');
    final s = sessions.sessionFor(p);
    await s.connect();
    await s.startRecording(dir);
    FakeTransport.created.last.deliver('a', '1');
    await Future<void>.delayed(Duration.zero);
    await s.stopRecording();
    final renamed = p.copy()
      ..name = 'New'
      ..host = 'other';
    expect(await sessions.recordingsOf(renamed), hasLength(1));
    sessions.dispose();
  });
}
