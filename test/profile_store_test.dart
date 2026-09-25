import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  late MemorySecretStore secrets;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    secrets = MemorySecretStore();
  });

  ConnectionProfile sample() => ConnectionProfile(
    name: 'Prod',
    host: 'mqtt.example.com',
    port: 8883,
    protocol: MqttProtocol.tls,
    version: MqttVersion.v5,
    username: 'alice',
    password: 's3cret',
    clientKeyPem: '-----BEGIN PRIVATE KEY-----',
    will: LastWill(enabled: true, topic: 'status', payload: 'offline'),
    subscriptions: [SubscriptionSpec(filter: 'a/#', qos: 1, noLocal: true)],
    pinnedTopics: ['a/b'],
    templates: [
      PublishTemplate(name: 't', topic: 'x', userProperties: {'k': 'v'}),
    ],
  );

  test('round trips profiles and keeps secrets out of preferences', () async {
    final store = ProfileStore(prefs, secrets);
    await store.save(sample());

    final raw = prefs.getString('profiles.v1')!;
    expect(raw, isNot(contains('s3cret')));
    expect(raw, isNot(contains('PRIVATE KEY')));
    expect(secrets.values.values.single, contains('s3cret'));

    final reloaded = ProfileStore(prefs, secrets);
    await reloaded.load();
    final p = reloaded.profiles.single;
    expect(p.name, 'Prod');
    expect(p.protocol, MqttProtocol.tls);
    expect(p.version, MqttVersion.v5);
    expect(p.password, 's3cret');
    expect(p.clientKeyPem, startsWith('-----BEGIN'));
    expect(p.will.enabled, isTrue);
    expect(p.subscriptions.single.noLocal, isTrue);
    expect(p.subscriptions.single.qos, 1);
    // Legacy pinned topics are migrated to dashboard value tiles.
    expect(p.dashboard.single.topic, 'a/b');
    expect(p.dashboard.single.type, TileType.value);
    expect(p.templates.single.userProperties, {'k': 'v'});
    expect(p.uri, 'mqtts://mqtt.example.com:8883');
  });

  test(
    'export excludes secrets by default and import creates copies',
    () async {
      final store = ProfileStore(prefs, secrets);
      final original = sample();
      await store.save(original);
      final json = store.exportJson(store.profiles);
      expect(json, isNot(contains('s3cret')));
      expect(jsonDecode(json)['format'], 'mqtteye.profiles');

      final n = await store.importJson(json);
      expect(n, 1);
      expect(store.profiles.length, 2);
      expect(store.profiles.last.id, isNot(original.id));
      expect(store.profiles.last.host, 'mqtt.example.com');
    },
  );

  test('delete removes secrets', () async {
    final store = ProfileStore(prefs, secrets);
    final p = sample();
    await store.save(p);
    await store.delete(p.id);
    expect(store.profiles, isEmpty);
    expect(secrets.values, isEmpty);
  });

  test('client id suffix', () {
    final p = ConnectionProfile(clientId: 'abc', appendRandomSuffix: true);
    expect(p.effectiveClientId(), startsWith('abc-'));
    p.appendRandomSuffix = false;
    expect(p.effectiveClientId(), 'abc');
  });

  test('QR export fits and never contains secrets', () async {
    final store = ProfileStore(prefs, secrets);
    final p = sample()
      ..caCertPem =
          '-----BEGIN CERTIFICATE-----\n${'A' * 1500}\n-----END CERTIFICATE-----'
      ..templates = [
        for (var i = 0; i < 20; i++)
          PublishTemplate(
            name: 'template $i',
            topic: 'a/b/$i',
            payload: 'x' * 40,
          ),
      ];
    final dropped = <String>[];
    final qr = store.exportForQr(p, dropped: dropped);
    expect(qr.length, lessThanOrEqualTo(ProfileStore.qrMaxLength));
    expect(qr, isNot(contains('s3cret')));
    expect(qr, isNot(contains('PRIVATE KEY')));
    expect(dropped, contains('saved messages'));

    final n = await store.importJson(qr);
    expect(n, 1);
    expect(store.profiles.single.host, 'mqtt.example.com');
    expect(store.profiles.single.password, isEmpty);
  });
}
