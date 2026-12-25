// Faults the reviewers found when they checked the fixes of the third review.
// Each test failed before.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/json_changes.dart';
import 'package:mqtteye/core/json_text.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/redactor.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/payload_check.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/alert_notifier.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/ui/widgets/publish_safety.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

class BrokenSecretStore extends MemorySecretStore {
  bool broken = true;
  @override
  Future<void> write(String key, String value) async {
    if (broken) throw Exception('key mismatch');
    await super.write(key, value);
  }

  @override
  Future<void> reset() async {
    broken = false;
    await super.reset();
  }
}

class Notices extends SystemNotifications {
  final shown = <String>[];
  @override
  Future<void> show({required String title, required String body}) async =>
      shown.add('$title: $body');
}

String redact(Object payload, {String topic = 'a/b'}) =>
    Redactor(const RedactionOptions())
        .payloadText(topic, payload is String ? payload : jsonEncode(payload));

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
    SharedPreferences.setMockInitialValues({});
  });

  group('protection', () {
    for (final readOnly in [false, true]) {
      testWidgets('changing the address while connecting does not leave the '
          'app at the old broker unprotected (read-only: $readOnly)', (
        t,
      ) async {
        final s = BrokerSession(
          profile: ConnectionProfile(
            host: 'plant',
            production: !readOnly,
            readOnly: readOnly,
          ),
          transportFactory: (p) {
            final f = FakeTransport(
              p,
              connectDelay: const Duration(seconds: 1),
            );
            FakeTransport.created.add(f);
            return f;
          },
        );
        s.connect();
        await t.pump(const Duration(milliseconds: 100));
        s.profile = s.profile.copy()
          ..host = 'test'
          ..production = false
          ..readOnly = false;
        await t.pump(const Duration(seconds: 3));
        expect(s.isConnected, isTrue);
        final open = FakeTransport.created.where((f) => f.connected);
        expect(open.map((f) => f.profile.host), everyElement('test'));
        await s.disconnect();
        s.dispose();
        await t.pump(const Duration(seconds: 1));
      });
    }

    test('replies that stop after a break say so', () async {
      final s = BrokerSession(
        profile: ConnectionProfile(
          host: 'plant',
          production: true,
          responders: [ResponderRule(replyTopic: 'tell')],
        ),
        transportFactory: FakeTransport.factory,
      );
      addTearDown(s.dispose);
      await s.connect();
      s.respondersPaused = false;
      FakeTransport.created.last.drop();
      expect(s.respondersPaused, isTrue);
      expect(s.notice, startsWith('Replies are paused'));
    });
  });

  test('a filter added later is not silent for the time before', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        subscriptions: [SubscriptionSpec(filter: 'other')],
      ),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    s.profile = s.profile.copy()
      ..subscriptions.add(SubscriptionSpec(filter: 'pump'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(s.observedSilence('pump', null).inMilliseconds, lessThan(150));
    expect(
      s.observedSilence('other', null).inMilliseconds,
      greaterThanOrEqualTo(200),
    );
    // A second filter for the same topics takes nothing away.
    s.profile = s.profile.copy()
      ..subscriptions.add(SubscriptionSpec(filter: 'other/#'));
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(
      s.observedSilence('other', null).inMilliseconds,
      greaterThanOrEqualTo(200),
    );
  });

  testWidgets('a connection lost while the app is open is still reported once '
      'it is left', (t) async {
    final prefs = await SharedPreferences.getInstance();
    final sessions = SessionManager(
      ProfileStore(prefs, MemorySecretStore()),
      AppSettings(prefs),
      transportFactory: FakeTransport.factory,
    );
    final system = Notices();
    final notifier = AlertNotifier(
      sessions,
      messengerKey: GlobalKey(),
      system: system,
      discreet: () => true,
    );
    final s = sessions.sessionFor(
      ConnectionProfile(
        name: 'Plant',
        host: 'p',
        alerts: [
          AlertRule(
            topicFilter: 'pump',
            condition: AlertCondition.any,
            notify: true,
          ),
        ],
      ),
    );
    s.connect();
    await t.pump(const Duration(seconds: 1));
    FakeTransport.nextFailure = 'gone';
    FakeTransport.created.last.drop();
    await t.pump(const Duration(minutes: 5));
    expect(system.shown, isEmpty);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    await t.pump(const Duration(minutes: 3));
    // Without the name: the content is hidden.
    expect(system.shown.single, isNot(contains('Plant')));
    await t.pump(const Duration(hours: 1));
    expect(system.shown, hasLength(1));
    notifier.dispose();
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  group('saved values', () {
    late Directory dir;
    late AppSettings settings;
    late SessionManager sessions;
    late BrokerSession s;

    Future<void> open() async {
      dir = await Directory.systemTemp.createTemp('snap');
      final prefs = await SharedPreferences.getInstance();
      settings = AppSettings(prefs)
        ..rememberValues = true
        ..chartHistoryHours = 1;
      sessions = SessionManager(
        ProfileStore(prefs, MemorySecretStore()),
        settings,
        transportFactory: FakeTransport.factory,
        snapshots: SnapshotStore(dir),
      );
      addTearDown(() async {
        sessions.dispose();
        await Future<void>.delayed(const Duration(milliseconds: 300));
        await dir.delete(recursive: true);
      });
      s = sessions.sessionFor(
        ConnectionProfile(
          id: 'p',
          host: 'p',
          subscriptions: [SubscriptionSpec(filter: '#')],
          dashboard: [DashboardTile.value('pump')],
        ),
      );
      await s.connect();
      for (final v in ['1', '2', '3']) {
        FakeTransport.created.last.deliver('pump', v);
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
    }

    test('deleted ones do not come back from the chart history', () async {
      await open();
      await sessions.saveAll();
      expect(await SnapshotStore(dir).load('p'), hasLength(3));
      s.clearData();
      await sessions.saveAll(all: false);
      expect(await SnapshotStore(dir).load('p'), isEmpty);
    });

    test('nor does a dashboard value someone else cleared', () async {
      await open();
      await sessions.saveAll();
      FakeTransport.created.last.deliver('pump', '');
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await sessions.saveAll(all: false);
      expect(await SnapshotStore(dir).load('p'), isEmpty);
    });

    test('switching them off while they are written leaves no file', () async {
      await open();
      final saving = sessions.saveAll();
      settings.rememberValues = false;
      await saving;
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(dir.listSync(), isEmpty);
    });
  });

  group('stored connections', () {
    test('a broken secure storage can be reset', () async {
      final secrets = BrokenSecretStore();
      final prefs = await SharedPreferences.getInstance();
      final store = ProfileStore(prefs, secrets);
      await store.load();
      final p = ConnectionProfile(host: 'h', password: 'pw');
      expect(await store.save(p), isFalse);
      expect(store.unstoredSecrets, {p.id});
      expect(await store.resetSecrets(), isTrue);
      expect(store.unstoredSecrets, isEmpty);
      final again = ProfileStore(prefs, secrets);
      await again.load();
      expect(again.profiles.single.password, 'pw');
    });

    test('restoring one that could not be read replaces it', () async {
      SharedPreferences.setMockInitialValues({
        'profiles.v1': jsonEncode([
          {'id': 'x', 'port': 'not a number'},
        ]),
      });
      final prefs = await SharedPreferences.getInstance();
      final store = ProfileStore(prefs, MemorySecretStore());
      await store.load();
      expect(store.unreadableProfiles, 1);
      await store.restore(
        ConnectionProfile(id: 'x', host: 'h'),
        withSecrets: false,
      );
      expect(store.unreadableProfiles, 0);
      expect(jsonDecode(prefs.getString('profiles.v1')!), hasLength(1));
    });

    test('no part of a shared connection carries a password', () async {
      final prefs = await SharedPreferences.getInstance();
      final store = ProfileStore(prefs, MemorySecretStore());
      const secret = '{"password":"hunter2"}';
      final p = ConnectionProfile(
        name: 'P',
        host: 'h',
        dashboard: [
          DashboardTile(
            type: TileType.button,
            topic: 'a',
            commandTopic: 'b',
            payload: secret,
            onPayload: secret,
            offPayload: secret,
          ),
        ],
        templates: [
          PublishTemplate(
            name: 'Hex',
            topic: 'a',
            encoding: 2,
            payload: utf8
                .encode(secret)
                .map((b) => b.toRadixString(16).padLeft(2, '0'))
                .join(' '),
          ),
          PublishTemplate(
            name: 'Base64',
            topic: 'token/abc123',
            encoding: 3,
            payload: base64Encode(utf8.encode(secret)),
            userProperties: {'password': 'hunter2', 'unit': 'C'},
          ),
        ],
      );
      for (final json in [
        store.exportJson([p]),
        store.exportForQr(p),
      ]) {
        expect(json, isNot(contains('hunter2')));
        expect(json, isNot(contains('68 75 6e 74 65 72 32')));
        expect(json, isNot(contains(base64Encode(utf8.encode(secret)))));
        expect(json, isNot(contains('abc123')));
      }
      // Whoever receives it learns that something must be filled in.
      final r = await store.import(store.exportJson([p]));
      expect(r.notes.single, contains('[secret]'));
      expect(p.dashboard.single.payload, secret);
    });
  });

  group('redaction', () {
    test('finds what it missed', () {
      for (final (payload, secret) in <(Object, String)>[
        ('user,password,hunter2', 'hunter2'),
        ('https://s3.example/x?X-Amz-Signature=abcdef12&x=1', 'abcdef12'),
        ({'clave': 'abcd'}, 'abcd'),
        ({'heslo': 'abcd'}, 'abcd'),
        ({'пароль': 'abcd'}, 'abcd'),
        ({'field': 'password', 'new': 'abcd'}, 'abcd'),
        ('password=my secret phrase', 'phrase'),
        ({'sender': 'Siti'}, 'Siti'),
        ({'card': '04A1B2'}, '04A1B2'),
        ({'uid': '04A1B2C3'}, '04A1B2C3'),
        ({'用户': '小明'}, '小明'),
        ('call 0060123456789', '123456789'),
        ({'devAddr': '26011F22'}, '26011F22'),
        ({'addr': 'A4CF12F45E31'}, 'A4CF12F45E31'),
        (
          {
            'loc': {'x': 12.5, 'y': 7},
          },
          '12.5',
        ),
      ]) {
        expect(redact(payload), isNot(contains(secret)), reason: '$payload');
      }
      expect(
        redact('password=abc1 user=bob'),
        'password=[secret] user=[personal-1]',
      );
    });

    test('leaves harmless values alone', () {
      for (final payload in <Object>[
        {'pan': 45, 'tilt': 10, 'name': 'Yard'},
        {'contact': 'open', 'name': 'Door'},
        {'plate': 61.5, 'name': 'Heater'},
        {'alarm_code': 17},
        {'pass': 3, 'fail': 0},
        {'tokens': 1200},
        {'energy': 13812345678},
        {
          'position': {'x': 1, 'y': 2},
        },
        '13812345678',
      ]) {
        final text = payload is String ? payload : jsonEncode(payload);
        expect(redact(payload), text);
      }
    });

    test('keeps JSON valid when a large number is hidden', () {
      final out = redact({'n': 4111111111111111});
      expect(jsonDecode(out), {'n': '[personal-1]'});
      expect(jsonDecode(redact('{"n": 4111111111111111, "n": 5}')), isMap);
    });
  });

  group('large numbers', () {
    const a = '{"a":1,"id":12345678901234567890}';
    const b = '{"a":1,"id":12345678901234567999}';
    DecodedPayload d(String t) =>
        PayloadCodec.decode(Uint8List.fromList(utf8.encode(t)));

    test('keep every digit', () {
      expect(
        JsonText.minify('{ "id" : 12345678901234567999 }'),
        b.replaceFirst('"a":1,', ''),
      );
      expect(PayloadCodec.prettyJsonOf(d(b)), contains('12345678901234567999'));
      expect('${(d(b).json! as Map)['id']}', '12345678901234567999');
      expect(PayloadCodec.numericFields(d(b))['id'], closeTo(1.2345e19, 1e16));
    });

    test('are told apart', () {
      final c = JsonChanges.between(d(a).json, d(b).json);
      expect(c.single.path, 'id');
      expect('${c.single.after}', '12345678901234567999');
    });

    test('laying out changes nothing else', () {
      for (final t in [
        '{}',
        '[]',
        '{"a":[],"b":{},"c":[1,-2.50,1e3,true,null]}',
        r'"q\"uo\\te"',
        '[{"x":"{[,:]}"},"\u00b0"]',
        ' 5 ',
      ]) {
        final v = jsonDecode(t);
        for (final out in [JsonText.pretty(t), JsonText.minify(t)]) {
          expect(jsonDecode(out), v, reason: out);
        }
        if (!t.contains('2.50')) {
          const wide = JsonEncoder.withIndent('  ');
          expect(JsonText.pretty(t), wide.convert(v));
          expect(JsonText.minify(t), jsonEncode(v));
        }
      }
      expect(JsonText.minify('[1.0, 2.50]'), '[1.0,2.50]');
    });
  });

  test('redaction also finds what the second look found', () {
    for (final (payload, secret) in <(Object, String)>[
      ({'令牌': 'abcd'}, 'abcd'),
      ('mosquitto_pub -h x -u bob -P Hunter3G -t a', 'Hunter3G'),
      ('login bob / Hunter9C', 'Hunter9C'),
      ('48°51\'30.1"N 2°17\'40.2"E', '51'),
      ({'latitud': 3.14}, '3.14'),
      ({'PassWord1': 'abcd'}, 'abcd'),
      ({'p@ssword': 'abcd'}, 'abcd'),
      ({'pass word': 'abcd'}, 'abcd'),
      ({'kunci': 'aB3xY9zQ1w'}, 'aB3xY9zQ1w'),
    ]) {
      expect(redact(payload), isNot(contains(secret)), reason: '$payload');
    }
  });

  test('hiding something leaves the rest of the JSON as it was', () {
    String at(String payload) => redact(payload, topic: 'users/siti/relay');
    for (final p in [
      '{"relay":[true]}',
      '{"t":"modes, [auto], [off]"}',
      '{"id":12345678901234567999}',
    ]) {
      expect(at(p), p);
    }
    expect(
      at('{"id":12345678901234567999,"password":"x"}'),
      '{"id":12345678901234567999,"password":"[secret]"}',
    );
    for (final p in [
      'ssh -P 22 host',
      '{"uid":7}',
      '{"graphics_card":"ok"}',
      'otp,2024-01-01',
    ]) {
      expect(at(p), p);
    }
    expect(at('pin|100|out'), 'pin|[secret]|out');
  });

  test('a very large integer passes a check for numbers', () {
    expect(
      FieldType.number.accepts(JsonText.decode('12345678901234567999')),
      isTrue,
    );
  });

  test('no topic of a shared connection carries a token', () async {
    final prefs = await SharedPreferences.getInstance();
    final store = ProfileStore(prefs, MemorySecretStore());
    final json = store.exportJson([
      ConnectionProfile(
        host: 'h',
        subscriptions: [SubscriptionSpec(filter: 'token/abc123/#')],
        pinnedTopics: ['token/abc123'],
        dashboard: [
          DashboardTile(
            type: TileType.button,
            topic: 'token/abc123/state',
            commandTopic: 'token/abc123/set',
          ),
          DashboardTile.value('kitchen/temp'),
        ],
        responders: [ResponderRule(replyTopic: 'token/abc123/reply')],
      ),
    ]);
    // The title of a tile is only its last level.
    expect(json, isNot(contains('abc123')));
    expect(json, contains('kitchen/temp'));
    expect((await store.import(json)).count, 1);
  });

  testWidgets('a subscription added while connecting is subscribed', (t) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        subscriptions: [SubscriptionSpec(filter: 'a')],
      ),
      transportFactory: (p) {
        final f = FakeTransport(p, connectDelay: const Duration(seconds: 1));
        FakeTransport.created.add(f);
        return f;
      },
    );
    s.connect();
    await t.pump(const Duration(milliseconds: 100));
    s.profile = s.profile.copy()
      ..subscriptions.add(SubscriptionSpec(filter: 'b'));
    await t.pump(const Duration(seconds: 2));
    expect(FakeTransport.created.last.subscribed.map((x) => x.filter), [
      'a',
      'b',
    ]);
    await s.disconnect();
    s.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a password left out of a shared message is not sent unasked', (
    t,
  ) async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    late BuildContext context;
    await t.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (c) {
            context = c;
            return const SizedBox();
          },
        ),
      ),
    );
    Future<bool> ask(String payload) => mayPublish(
      context,
      s,
      action: 'Publish',
      request: PublishRequest(
        topic: 'a',
        payload: Uint8List.fromList(utf8.encode(payload)),
      ),
    );
    expect(await ask('{"password":"x"}'), isTrue);
    final answer = ask('{"password":"[secret]"}');
    await t.pumpAndSettle();
    expect(find.text('Send without the password?'), findsOneWidget);
    await t.tap(find.text('Cancel'));
    await t.pumpAndSettle();
    expect(await answer, isFalse);
  });

  testWidgets('an alert shows the reading, once while it lasts', (t) async {
    final prefs = await SharedPreferences.getInstance();
    final sessions = SessionManager(
      ProfileStore(prefs, MemorySecretStore()),
      AppSettings(prefs),
      transportFactory: FakeTransport.factory,
    );
    final messenger = GlobalKey<ScaffoldMessengerState>();
    final notifier = AlertNotifier(sessions, messengerKey: messenger);
    await t.pumpWidget(
      MaterialApp(
        scaffoldMessengerKey: messenger,
        home: const Scaffold(body: SizedBox()),
      ),
    );
    final s = sessions.sessionFor(
      ConnectionProfile(
        host: 'p',
        subscriptions: [SubscriptionSpec(filter: '#')],
        alerts: [
          AlertRule(topicFilter: 'pump', value: '80', cooldownSeconds: 0),
        ],
      ),
    );
    s.connect();
    await t.pump(const Duration(seconds: 1));
    FakeTransport.created.last.deliver('pump', '81.5');
    await t.pump(const Duration(seconds: 1));
    expect(find.text('81.5'), findsOneWidget);
    await t.pump(const Duration(seconds: 10));
    await t.pumpAndSettle();
    FakeTransport.created.last.deliver('pump', '82');
    await t.pump(const Duration(seconds: 1));
    expect(find.text('82'), findsNothing);
    expect(s.alertLog, hasLength(2));
    // Back to normal in between: that is a new event.
    FakeTransport.created.last.deliver('pump', '20');
    FakeTransport.created.last.deliver('pump', '83');
    await t.pumpAndSettle(); // The old one leaves first.
    expect(find.text('83'), findsOneWidget);
    notifier.dispose();
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });
}
