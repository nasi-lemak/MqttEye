import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/redactor.dart';
import 'package:mqtteye/models/mqtt_message.dart';

MqttMessageRecord msg(
  Object payload, {
  String topic = 'a/b',
  Map<String, String> props = const {},
  String? response,
  Uint8List? correlation,
}) => MqttMessageRecord(
  id: 1,
  topic: topic,
  payload: payload is Uint8List
      ? payload
      : Uint8List.fromList(
          utf8.encode(payload is String ? payload : jsonEncode(payload)),
        ),
  qos: 1,
  retain: true,
  timestamp: DateTime(2026),
  userProperties: props,
  responseTopic: response,
  correlationData: correlation,
);

String run(
  Object payload, {
  String topic = 'a/b',
  RedactionOptions options = const RedactionOptions(),
}) => utf8.decode(
  Redactor(options).redact(msg(payload, topic: topic)).message.payload,
);

void main() {
  group('hides', () {
    // Each secret must not appear anywhere in the output.
    final cases = <String, (Object, List<String>)>{
      'fields by name': (
        {
          'password': 'hunter2',
          'apiKey': 'k-123',
          'wifi': {'ssid': 'HomeNet', 'psk': 'letmein99'},
          'accessToken': 'abc',
          'network_key': [1, 2, 33],
          'user': 'siti',
          'phone': 60123456789,
        },
        [
          'hunter2',
          'k-123',
          'HomeNet',
          'letmein99',
          '"abc"',
          '33',
          'siti',
          '60123456789',
        ],
      ),
      'everything inside credentials': (
        {
          'credentials': {
            'a': 'one',
            'b': ['two', 3333],
          },
        },
        ['one', 'two', '3333'],
      ),
      'positions': (
        {
          'lat': 3.139003,
          'lon': 101.686855,
          'pos': {'latitude': 4.5, 'lng': 100.25},
          'geometry': {
            'coordinates': [101.6, 3.1],
          },
        },
        ['3.139', '101.68', '4.5', '100.25', '101.6'],
      ),
      'JSON inside a string': (
        {
          'body': jsonEncode({'token': 'inner-secret'}),
        },
        ['inner-secret'],
      ),
      'a name used twice': ('{"password":"first","password":true}', ['first']),
      'broken JSON': ('{"password":"open sesame", "x":', ['open sesame']),
      'key=value': ('user=siti;password=abc123;t=21.5', ['siti', 'abc123']),
      'a password with a space': (
        'login ok\nWiFi password: open sesame\nt=21',
        ['open', 'sesame'],
      ),
      'a query': ('GET /x?token=abcd&unit=c', ['abcd']),
      'an address with login': (
        'mqtt://siti:pw1@10.0.0.5:1883',
        ['siti', 'pw1', '10.0.0.5'],
      ),
      'a bearer header': (
        'Authorization: Bearer abcdefgh12345',
        ['abcdefgh12345'],
      ),
      'a private key': (
        '-----BEGIN PRIVATE KEY-----\nMIIabc\n-----END PRIVATE KEY-----',
        ['MIIabc'],
      ),
      'a cut-off private key': (
        'x -----BEGIN PRIVATE KEY-----\nMIIabc',
        ['MIIabc'],
      ),
      'a JWT': (
        'eyJhbGciOiJI.eyJzdWIiOiIx.sig_n4ture',
        ['eyJzdWIi', 'sig_n4ture'],
      ),
      'a long code': (
        'id 9f86d081884c7d659a2feaa0c55ad015a3bf4f1b',
        ['9f86d08'],
      ),
      'mail and phone': (
        'ask siti@example.com or +60 12-345 6789',
        ['siti@', '345 6789'],
      ),
      'network addresses': (
        'a4:c1:38:9f:02:be 192.168.1.20 fe80::1ff:fe23:4567:890a',
        ['a4:c1', '192.168', 'fe80', '890a'],
      ),
      'NMEA': (r'$GPGGA,123519,4807.038,N,01131.000,E,1,08', ['4807', '01131']),
      'a pair of coordinates': ('3.139003,101.686855', ['3.139', '101.68']),
      'device numbers': (
        {
          'imei': 356938035643809,
          'ieee_address': '0x00158d0001a2b3c4',
          'ref': '123e4567-e89b-12d3-a456-426614174000',
        },
        ['356938035643809', '00158d', '123e4567'],
      ),
      'Chinese field names': ({'密码': '开门', '温度': 21}, ['开门']),
    };
    cases.forEach((name, c) {
      test(name, () {
        final out = run(c.$1);
        for (final secret in c.$2) {
          expect(out, isNot(contains(secret)));
        }
      });
    });
  });

  test('leaves measurements alone, byte for byte', () {
    for (final p in [
      '{"temperature": 21.50, "humidity":48, "battery":87}',
      '{"timestamp":1767225600000,"value":1234567890123}',
      '2026-12-25T08:00:00Z',
      '21.5',
      'ON',
      '{"action":"single","linkquality":140,"pin":5,"key":"KEY_POWER"}',
      '{"version":"1.2.3","fw":"2026.10.1","time":"12:30:45"}',
      '{"pass":true,"location":"kitchen","code":12}',
      'home/livingroom/lamp-ceiling/brightness/set/state/value',
      '',
    ]) {
      final r = Redactor(const RedactionOptions()).redact(msg(p));
      expect(
        r.changed,
        isFalse,
        reason: '$p -> ${utf8.decode(r.message.payload)}',
      );
      expect(utf8.decode(r.message.payload), p);
    }
  });

  test('a topic says what its plain value is', () {
    expect(run('hunter2', topic: 'dev/1/wifi/password'), '[secret]');
    expect(run('3.139', topic: 'car/latitude'), '[location-1]');
    expect(run('21.5', topic: 'car/temperature'), '21.5');
  });

  test('topics keep their structure and devices stay distinguishable', () {
    final r = Redactor(const RedactionOptions());
    String t(String topic) => r.redact(msg('1', topic: topic)).message.topic;
    expect(t('ble/a4c1389f02be/temp'), 'ble/[address-1]/temp');
    expect(t('ble/a4c1389f0fff/temp'), 'ble/[address-2]/temp');
    expect(t('ble/A4C1389F02BE/hum'), 'ble/[address-1]/hum');
    expect(
      t('shellies/shelly1-A4CF12F45E31/relay'),
      'shellies/shelly1-[address-3]/relay',
    );
    expect(t('users/siti@example.com/door'), 'users/[personal-1]/door');
    expect(t('home/kitchen/temp'), 'home/kitchen/temp');
  });

  test('MQTT 5 properties are covered', () {
    final r = Redactor(const RedactionOptions()).redact(
      msg(
        '1',
        props: {'token': 'abc', 'site': 'KL', 'from': 'siti@example.com'},
        response: 'reply/a4c1389f02be',
        correlation: Uint8List.fromList([1, 2]),
      ),
    );
    expect(r.message.userProperties, {
      'token': '[secret]',
      'site': 'KL',
      'from': '[personal-1]',
    });
    expect(r.message.responseTopic, 'reply/[address-1]');
    expect(r.message.correlationData, isNull);
  });

  test('binary payloads are left out, packed ones become readable', () {
    final binary = Uint8List.fromList([0, 1, 2, 0xff]);
    expect(run(binary), '[binary, 4 bytes]');
    final gz = Uint8List.fromList(
      gzip.encode(utf8.encode('{"password":"hunter2","t":21}')),
    );
    expect(run(gz), '{"password":"[secret]","t":21}');
    // Also when the user keeps binary payloads: a known secret is not kept.
    final keep = RedactionOptions(
      kinds: {...const RedactionOptions().kinds}..remove(Sensitive.unreadable),
    );
    expect(run(gz, options: keep), contains('[secret]'));
    expect(Redactor(keep).redact(msg(binary)).message.payload, binary);
  });

  test('own words are hidden as text and as field names', () {
    const o = RedactionOptions(words: ['Bukit Jalil', 'recipe']);
    expect(run('pump at bukit jalil ok', options: o), 'pump at [hidden-1] ok');
    expect(
      run({'recipe': 42, 't': 1}, options: o),
      '{"[hidden-1]":"[hidden-2]","t":1}',
    );
  });

  test('kinds can be switched off one by one', () {
    const only = RedactionOptions(kinds: {Sensitive.secrets});
    expect(
      run({'password': 'x', 'ip': '10.0.0.1', 'lat': 3.1}, options: only),
      '{"password":"[secret]","ip":"10.0.0.1","lat":3.1}',
    );
  });

  test('the original message is not changed', () {
    final m = msg({'password': 'hunter2'}, topic: 'x/a4c1389f02be');
    final before = [...m.payload];
    final r = Redactor(const RedactionOptions()).redact(m);
    expect(r.changed, isTrue);
    expect(m.payload, before);
    expect(m.topic, 'x/a4c1389f02be');
  });

  test('is fast on hostile and large text', () {
    for (final (name, text) in [
      ('a', 'a' * 200000),
      ('1.', '1.' * 100000),
      ('a:', 'a:' * 100000),
      ('open quote', 'a:"' * 60000),
      ('a@', 'a@' * 100000),
      ('hex', 'ab1' * 60000),
      ('ab:', 'ab:' * 60000),
      ('dash', 'a-1' * 60000),
      ('backslash', '"${'\\' * 100000}'),
      ('pem', '-----BEGIN A-----' * 5000),
      ('spaces', 'password ${' ' * 100000}'),
    ]) {
      final sw = Stopwatch()..start();
      run(text);
      sw.stop();
      expect(sw.elapsedMilliseconds, lessThan(2500), reason: name);
    }
  });
}
