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
      'alarm and lock codes': (
        [
          {'command': 'DISARM', 'code': '1234'},
          {'pin_code': 9876, 'pin': 123, 'user_code': '55512'},
        ],
        ['1234', '9876', '123', '55512'],
      ),
      'passwords under other names': (
        {
          'wifi_pw': 'aa1',
          'pw': 'bb2',
          'userpw': 'cc3',
          'mqtt_pw': 'dd4',
          'password2': 'ee5',
          'passwort1': 'ff6',
          'WifiKey': 'gg7',
          'key': 'hunter2!',
          'mfa': 'hh8',
          'otpCode': 'ii9',
          'psk_hex': 'jj0',
          'wifi密码': 'kk1',
          'currentPassword': 'll2',
          'newpassword': 'mm3',
        },
        [
          'aa1',
          'bb2',
          'cc3',
          'dd4',
          'ee5',
          'ff6',
          'gg7',
          'hunter2',
          'hh8',
          'ii9',
          'jj0',
          'kk1',
          'll2',
          'mm3',
        ],
      ),
      'pairs and other languages': (
        {
          'headers': [
            ['password', 'aa1!x'],
          ],
          'contraseña': 'bb2',
          'mot_de_passe': 'cc3',
          'senha': 'dd4',
          '手机号': '13812345678',
        },
        ['aa1!x', 'bb2', 'cc3', 'dd4', '13812345678'],
      ),
      'XML': (
        '<cfg><ssid>Home</ssid><password>hunter2</password></cfg>',
        ['hunter2', 'Home'],
      ),
      'name and value pairs': (
        {
          'metrics': [
            {'name': 'Node/password', 'value': 'aa1'},
            {'name': 'password', 'value': 'hunter2'},
            {'key': 'token', 'val': 'zz9'},
          ],
        },
        ['hunter2', 'zz9'],
      ),
      'passwords in sentences': (
        'password hunter2, PIN is 4711; 密码是8812 kata laluan ialah rahsia1',
        ['hunter2', '4711', '8812', 'rahsia1'],
      ),
      'a signed address': (
        'https://b.example/x?X-Amz-Date=2026&X-Amz-Signature=fe5f80',
        ['fe5f80'],
      ),
      'JSON packed as base64': (
        {'data': base64Encode(utf8.encode('{"password":"hunter2","t":1}'))},
        [base64Encode(utf8.encode('{"password":"hunter2","t":1}'))],
      ),
      'people under other names': (
        {
          'patient_name': 'Siti Aminah',
          'patientId': 'P-77',
          'dateOfBirth': '1990-01-01',
          'name': 'Aminah',
          'plate_no': 'WXY1234',
          'rfid': '04A1B2',
          'badge_no': 5512,
        },
        ['Siti', 'P-77', '1990', 'Aminah', 'WXY1234', '04A1B2', '5512'],
      ),
      'numbers of people': (
        'card 4111 1111 1111 1111 iban DE89370400440532013000 ic 900101-14-5678 '
            'tel 012-345 6789 or 13812345678 or (555) 123-4567 '
            'id 11010519491231002X',
        ['4111', 'DE89', '900101', '6789', '13812345678', '4567', '110105'],
      ),
      'host names': (
        'cannot reach pump-3.plant.example.com, retrying mqtt://plc-7:1883 and '
            'nas.local; also mqtts://bob:pw12@broker.acme.my/x',
        ['plant.example', 'plc-7', 'nas.local', 'acme', 'pw12'],
      ),
      'host names in fields that say nothing': (
        {'msg': 'ntp from time.acme.com ok', 'src': 'gw1.lan'},
        ['acme', 'gw1'],
      ),
      'hosts of many countries': (
        'mqtt.acme.us iot.acme.ai x.acme.app a.b.se www.acme.co.nz '
            'mqtt.acme.com.hk hub.home',
        ['acme', 'a.b', 'hub.home'],
      ),
      'plates in Chinese': (
        '车牌号WXY1234 访客车牌：VAB 77 车牌 QAA9988',
        ['WXY', 'VAB', 'QAA'],
      ),
      'a name in small letters': ('hi, my name is john tan', ['john', 'tan']),
      'people and vehicles in Malay and by role': (
        {
          'pemandu': 'Tan Wei Ming',
          'no_plat': 'WXY1234',
          'vehicle_no': 'VAB88',
          'operator': 'Siti Aminah',
          '司机': '王小明',
        },
        ['Tan', 'WXY1234', 'VAB88', 'Siti', '王小明'],
      ),
      'a role and a name': (
        'Driver Tan Wei Ming at gate 2, operator: Siti Aminah',
        ['Wei', 'Siti'],
      ),
      'number plates': (
        'gate opened for car WXY 1234, vehicle number: VAB 77, 车牌 京A12345, '
            'visitor 粤B·D8888',
        ['1234', 'VAB', '12345', 'D8888'],
      ),
      'names in sentences': (
        'signed by Siti Aminah binti Omar. My name is John Tan, 联系人：王小明',
        ['Siti', 'Aminah', 'Omar', 'John', 'Tan', '王小明'],
      ),
      'street addresses': (
        'deliver to 12, Jalan Ampang 5 or 221 Baker Street, Hauptstraße 5, '
            '上海市中山路88号',
        ['Ampang', 'Baker', 'Hauptstraße', '中山路'],
      ),
      'codes in sentences': (
        'door code is 4711#, api key ab12cd34, kod pintu 9921A',
        ['4711', 'ab12cd34', '9921A'],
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
      '{"contact":true,"name":"Front door","label":"Hall"}',
      '{"pw":120,"pass_rate":0.98,"status_code":200}',
      '{"name":"temperature","value":21.5}',
      'password changed by the user, PIN required',
      'car 3 left, plate 40 degrees, truck is in bay 2, vehicle stopped',
      'CO2 412 ppm, PM10 12, line 3.5 at station 4.2, v1.2.3',
      'sensor.kitchen_temperature is on, light.hall changed, main.dart loaded',
      '{"entity":"binary_sensor.front_door","file":"config.yaml","e":"a.b.c"}',
      'Pump signed off, checked by the system, door code changed',
      '{"Pump1.In":4.2,"Line.At":3,"tank.out.in":1,"weight.net":3.5}',
      '{"valve.local":true,"temp.internal":40,"mode":"stopped.it restarted"}',
      'Motor stopped.It restarted',
      '加热回路1号 输送管道3号 签名验证失败',
      'Operator Panel Fault 3, Driver Board Overheat, Operator Mode Auto',
      '{"operator":"auto","engineer":"on site"}',
      '3 Servo Drive fault, Sent Via Modbus 3, Checked by Watchdog',
      'truck CO2 412 ppm, plate T1 85 C, car PM 10',
      'press Street View, 5 Road closures, 2 pumps in Hall',
      '{"counter":1700000000000000,"order":"900101-1","ratio":"3-4"}',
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

  test('someone named once is recognised in other messages', () {
    final r = Redactor(const RedactionOptions());
    final named = msg({'driver': 'Tan Wei Ming'});
    final text = msg('please ask Tan Wei Ming', topic: 'badge/tan.wei.ming');
    expect(r.mayName(named), isTrue);
    r.redact(named);
    final out = r.redact(text).message;
    expect(utf8.decode(out.payload), 'please ask [personal-1]');
    expect(out.topic, 'badge/[personal-1]');
    expect(r.topic('gate/tan_wei_ming/state'), 'gate/[personal-1]/state');
  });

  test('a topic says what its plain value is', () {
    expect(run('hunter2', topic: 'dev/1/wifi/password'), '[secret]');
    expect(run('3.139', topic: 'car/latitude'), '[location-1]');
    expect(run('21.5', topic: 'car/temperature'), '21.5');
  });

  test('a topic level can say what the next one is', () {
    final r = Redactor(const RedactionOptions());
    expect(r.topic('users/john.smith/state'), 'users/[personal-1]/state');
    expect(r.topic('owntracks/john/phone'), 'owntracks/[personal-2]/phone');
    expect(r.topic('token/abc123secret'), 'token/[secret]');
    for (final t in [
      'user/status',
      'driver/state',
      'token/refresh',
      'zigbee/contact/front_door',
      'homeassistant/binary_sensor/hall/state',
      'plant/Pump1.In/value',
      'plant/pump1.in/value',
    ]) {
      expect(r.topic(t), t);
    }
  });

  test('something hidden is not hidden twice', () {
    expect(run('token=Bearer abcdefgh12345'), isNot(contains(']]')));
    expect(run({'a': 'password=[secret]'}), '{"a":"password=[secret]"}');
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
