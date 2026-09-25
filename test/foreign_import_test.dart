import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/foreign_import.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

const pem = '-----BEGIN CERTIFICATE-----\nMIIB\n-----END CERTIFICATE-----';
const keyPem = '-----BEGIN PRIVATE KEY-----\nMIIE\n-----END PRIVATE KEY-----';

/// Shape of MQTT Explorer's settings.json.
final mqttExplorer = {
  'ConnectionManager_connections': {
    'a1': {
      'configVersion': 1,
      'certValidation': true,
      'clientId': 'mqtt-explorer-1234',
      'id': 'a1',
      'name': 'Home',
      'encryption': false,
      'subscriptions': [
        {'topic': '#', 'qos': 0},
        {'topic': r'$SYS/#', 'qos': 1},
      ],
      'type': 'mqtt',
      'host': '192.168.1.10',
      'port': 1883,
      'protocol': 'mqtt',
      'username': 'bob',
      'password': 'pw',
    },
    'b2': {
      'certValidation': false,
      'id': 'b2',
      'name': 'Cloud WSS',
      'encryption': true,
      'subscriptions': ['sensors/#'],
      'host': 'broker.example.com',
      'port': 443,
      'protocol': 'ws',
      'basePath': 'mqtt',
      'selfSignedCertificate': {
        'name': 'ca.pem',
        'data': base64Encode(utf8.encode(pem)),
      },
      'clientCertificate': {
        'name': 'client.crt',
        'data': base64Encode(utf8.encode(pem)),
      },
      'clientKey': {
        'name': 'client.key',
        'data': base64Encode(utf8.encode(keyPem)),
      },
    },
  },
  'Settings_theme': 'dark',
};

/// Shape of an MQTTX "Export data" JSON file.
final mqttx = [
  {
    'id': 'x1',
    'clientId': 'mqttx_abc',
    'name': 'EMQX',
    'clean': false,
    'protocol': 'wss',
    'host': 'broker.emqx.io',
    'port': 8084,
    'keepalive': 30,
    'connectTimeout': 5,
    'reconnect': false,
    'username': 'u',
    'password': 'p',
    'path': '/mqtt',
    'certType': 'self',
    'ssl': true,
    'mqttVersion': '5.0',
    'rejectUnauthorized': false,
    'clientIdWithTime': true,
    'ALPNProtocols': ['x-amzn-mqtt-ca'],
    'ca': '/Users/me/certs/ca.pem',
    'cert': pem,
    'key': '',
    'subscriptions': [
      {'topic': 'testtopic/#', 'qos': 1, 'nl': true, 'rap': false, 'rh': 0},
      {'topic': 'off', 'qos': 0, 'disabled': true},
    ],
    'will': {
      'lastWillTopic': 'status',
      'lastWillPayload': 'offline',
      'lastWillQos': 1,
      'lastWillRetain': true,
    },
    'properties': {'sessionExpiryInterval': 3600},
    'messages': [],
  },
  {
    'id': 'x2',
    'name': '',
    'protocol': 'mqtt',
    'host': 'mqtt://localhost',
    'port': 1883,
    'ssl': false,
    'certType': '',
    'mqttVersion': '3.1.1',
    'subscriptions': [],
  },
];

void main() {
  test('reads MQTT Explorer settings', () {
    final r = ForeignImport.tryParse(mqttExplorer)!;
    expect(r.source, 'MQTT Explorer');
    expect(r.profiles, hasLength(2));
    final home = r.profiles.firstWhere((p) => p.name == 'Home');
    expect(home.host, '192.168.1.10');
    expect(home.protocol, MqttProtocol.tcp);
    expect(home.clientId, 'mqtt-explorer-1234');
    expect(home.username, 'bob');
    expect(home.password, 'pw');
    expect(home.subscriptions.map((s) => (s.filter, s.qos)), [
      ('#', 0),
      (r'$SYS/#', 1),
    ]);

    final cloud = r.profiles.firstWhere((p) => p.name == 'Cloud WSS');
    expect(cloud.protocol, MqttProtocol.wss);
    expect(cloud.wsPath, '/mqtt');
    expect(cloud.allowUntrusted, isTrue);
    expect(cloud.caCertPem, pem);
    expect(cloud.clientCertPem, pem);
    expect(cloud.clientKeyPem, keyPem);
    expect(cloud.subscriptions.single.filter, 'sensors/#');
    expect(r.notes, isEmpty);
  });

  test('reads MQTTX exports', () {
    final r = ForeignImport.tryParse(mqttx)!;
    expect(r.source, 'MQTTX');
    final p = r.profiles.first;
    expect(p.name, 'EMQX');
    expect(p.protocol, MqttProtocol.wss);
    expect(p.port, 8084);
    expect(p.wsPath, '/mqtt');
    expect(p.version, MqttVersion.v5);
    expect(p.clientId, 'mqttx_abc');
    expect(p.appendRandomSuffix, isTrue);
    expect(p.cleanSession, isFalse);
    expect(p.keepAlive, 30);
    expect(p.connectTimeout, 5);
    expect(p.autoReconnect, isFalse);
    expect(p.sessionExpiry, 3600);
    expect(p.allowUntrusted, isTrue);
    expect(p.alpn, 'x-amzn-mqtt-ca');
    expect(p.clientCertPem, pem);
    expect(p.will.enabled, isTrue);
    expect(p.will.topic, 'status');
    expect(p.will.qos, 1);
    expect(p.will.retain, isTrue);
    expect(p.subscriptions.first.noLocal, isTrue);
    expect(p.subscriptions.first.retainAsPublished, isFalse);
    expect(p.subscriptions.last.enabled, isFalse);
    // The CA was a path on the exporting computer.
    expect(r.notes.single, contains('/Users/me/certs/ca.pem'));

    final local = r.profiles.last;
    expect(local.name, 'localhost');
    expect(local.host, 'localhost');
    expect(local.protocol, MqttProtocol.tcp);
    expect(local.subscriptions.single.filter, '#');
  });

  test('ignores unrelated JSON and MqttEye exports', () {
    expect(ForeignImport.tryParse({'foo': 1}), isNull);
    expect(
      ForeignImport.tryParse({
        'profiles': [ConnectionProfile(host: 'h').toJson()],
      }),
      isNull,
    );
    expect(
      ForeignImport.tryParse(ConnectionProfile(host: 'h').toJson()),
      isNull,
    );
  });

  test('ProfileStore imports foreign files and keeps secrets', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final secrets = MemorySecretStore();
    final store = ProfileStore(prefs, secrets);
    final r = await store.import(jsonEncode(mqttx));
    expect(r.count, 2);
    expect(r.source, 'MQTTX');
    final loaded = ProfileStore(prefs, secrets);
    await loaded.load();
    final p = loaded.profiles.firstWhere((p) => p.name == 'EMQX');
    expect(p.password, 'p');
    expect(prefs.getString('profiles.v1'), isNot(contains('"p"')));
  });
}
