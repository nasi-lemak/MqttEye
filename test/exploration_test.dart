import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/broker_address.dart';
import 'package:mqtteye/core/cert_check.dart';
import 'package:mqtteye/core/chart_fields.dart';
import 'package:mqtteye/core/formatters.dart';
import 'package:mqtteye/core/json_changes.dart';
import 'package:mqtteye/core/json_path.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/ui/widgets/value_chart.dart';

var _id = 0;
MqttMessageRecord msg(String topic, String v, [DateTime? at]) =>
    MqttMessageRecord(
      id: ++_id,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(v)),
      qos: 0,
      retain: false,
      timestamp: at ?? DateTime.now(),
    );

void main() {
  group('tree rows', () {
    test('levels with one child and no value share a row', () {
      final tree = TopicTree()
        ..add(msg('a/b/c/x', '1'))
        ..add(msg('a/b/c/y', '2'));
      var rows = tree.visibleRows();
      expect(rows.single.label, 'a/b/c');
      expect(rows.single.nodes, hasLength(3));
      tree.setRowExpanded(rows.single, true);
      rows = tree.visibleRows();
      expect(rows.map((r) => r.label), ['a/b/c', 'x', 'y']);
      expect(rows[1].depth, 1);
      // A value on the way needs a row of its own.
      tree.add(msg('a/b', 'own'));
      expect(tree.visibleRows().map((r) => r.label).first, 'a/b');
    });

    test('reveal opens every level above a topic', () {
      final tree = TopicTree()
        ..add(msg('a/b/c', '1'))
        ..add(msg('a/d', '1'));
      expect(tree.reveal('a/b/c'), isTrue);
      expect(tree.visibleRows().any((r) => r.node.path == 'a/b/c'), isTrue);
      expect(tree.reveal('nope'), isFalse);
    });

    test('valueAt gives the value of an earlier moment', () {
      final t0 = DateTime(2026, 1, 1, 12);
      final tree = TopicTree()
        ..add(msg('a', '1', t0))
        ..add(msg('a', '2', t0.add(const Duration(seconds: 10))));
      final n = tree.find('a')!;
      expect(n.valueAt(t0.add(const Duration(seconds: 5)))!.decoded.text, '1');
      expect(n.valueAt(t0.subtract(const Duration(seconds: 1))), isNull);
    });
  });

  group('JSON changes', () {
    test('finds added, changed and removed leaves', () {
      final c = JsonChanges.between(
        {
          'a': 1,
          'b': {'c': 2, 'gone': true},
          'l': [1, 2],
        },
        {
          'a': 1,
          'b': {'c': 3},
          'l': [1, 5, 6],
          'new': 'x',
        },
      );
      expect(
        {for (final x in c) x.path},
        {'b.c', 'b.gone', 'l[1]', 'l[2]', 'new'},
      );
      expect(c.firstWhere((x) => x.path == 'b.gone').removed, isTrue);
    });

    test('its paths can be used where the app takes a JSON path', () {
      final json = {
        'sensor': {
          'values': [
            {'t': 7},
          ],
        },
      };
      final p = JsonChanges.between(null, json);
      expect(p, isNotEmpty);
      const path = 'sensor.values[0].t';
      expect(
        JsonChanges.child(
          JsonChanges.child(
            JsonChanges.child(JsonChanges.child('', 'sensor'), 'values'),
            0,
          ),
          't',
        ),
        path,
      );
      expect(JsonPath.get(json, path), 7);
      expect(JsonChanges.addressable(JsonChanges.child('', 'a.b')), isFalse);
    });
  });

  test('charts start with a measurement, not housekeeping', () {
    expect(
      ChartFields.pick([
        {'battery': 91, 'linkquality': 120, 'temperature': 21.4},
        {'battery': 91, 'linkquality': 133, 'temperature': 21.6},
      ]),
      'temperature',
    );
    expect(
      ChartFields.pick([
        {'seq': 1, 'x': 5},
        {'seq': 2, 'x': 5},
      ]),
      'x',
    );
    expect(ChartFields.pick([]), isNull);
  });

  test('a chart line breaks where data is missing', () {
    final t0 = DateTime(2026);
    ChartPoint p(int s) => ChartPoint(t0.add(Duration(seconds: s)), 1);
    final pts = MultiChart.withGaps([p(0), p(2), p(4), p(6), p(300), p(302)]);
    expect(pts.indexOf(null), 4);
    expect(pts.whereType<ChartPoint>(), hasLength(6));
    expect(MultiChart.withGaps([p(0), p(60), p(120), p(180)]), hasLength(4));
  });

  test('intervals keep their precision when short', () {
    expect(Fmt.interval(const Duration(milliseconds: 80)), '80 ms');
    expect(Fmt.interval(const Duration(milliseconds: 1500)), '1.5 s');
    expect(Fmt.interval(const Duration(seconds: 42)), '42 s');
  });

  group('broker addresses', () {
    test('URLs are taken apart', () {
      final a = BrokerAddress.parse('mqtts://me:p%40ss@b.example.com')!;
      expect(a.protocol, MqttProtocol.tls);
      expect(
        (a.host, a.port, a.username, a.password),
        ('b.example.com', 8883, 'me', 'p@ss'),
      );
      final w = BrokerAddress.parse('wss://b.example.com:8084/mqtt')!;
      expect((w.protocol, w.port, w.path), (MqttProtocol.wss, 8084, '/mqtt'));
      expect(BrokerAddress.parse('10.0.0.5:1884')!.port, 1884);
      expect(BrokerAddress.parse('broker')!.host, 'broker');
      expect(BrokerAddress.parse('fe80::1')!.host, 'fe80::1');
      expect(BrokerAddress.parse('ftp://x'), isNull);
      expect(BrokerAddress.parse('://'), isNull);
    });

    test('knows what stays on the local network', () {
      for (final h in ['192.168.1.4', 'homeassistant.local', 'nas', '::1']) {
        expect(BrokerAddress.isLocal(h), isTrue, reason: h);
      }
      for (final h in ['broker.example.com', '8.8.8.8', '172.40.0.1']) {
        expect(BrokerAddress.isLocal(h), isFalse, reason: h);
      }
    });
  });

  test('certificates are checked before they are saved', () {
    final dir = Directory.systemTemp.createTempSync('certs');
    addTearDown(() => dir.deleteSync(recursive: true));
    for (final n in ['a', 'b']) {
      final r = Process.runSync('openssl', [
        'req', '-x509', '-newkey', 'rsa:2048', '-nodes', '-days', '1', //
        '-keyout', '${dir.path}/$n.key', '-out', '${dir.path}/$n.crt',
        '-subj', '/CN=$n',
      ]);
      expect(r.exitCode, 0);
    }
    String read(String f) => File('${dir.path}/$f').readAsStringSync();
    expect(CertCheck.ca(read('a.crt')), isNull);
    expect(CertCheck.certificate(read('a.crt')), isNull);
    expect(CertCheck.key(read('a.key'), certificate: read('a.crt')), isNull);
    expect(
      CertCheck.key(read('b.key'), certificate: read('a.crt')),
      contains('does not belong'),
    );
    expect(CertCheck.ca(read('a.key')), contains('private key'));
    expect(CertCheck.key(read('a.crt')), contains('not a private key'));
    expect(CertCheck.ca('hello'), contains('-----BEGIN'));
    expect(
      CertCheck.ca(
        '${read('a.crt').substring(0, 300)}\n-----END CERTIFICATE-----',
      ),
      contains('could not be read'),
    );
  });
}
