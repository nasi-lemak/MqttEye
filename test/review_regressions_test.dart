import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/formatters.dart';
import 'package:mqtteye/core/json_path.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/protobuf.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/core/text_diff.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

Uint8List b(List<int> x) => Uint8List.fromList(x);

var _id = 0;
MqttMessageRecord rec(String topic, List<int> p) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: b(p),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  test('hostile protobuf lengths are rejected, not thrown', () {
    final evil = b([
      0x0A,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
      0xFF,
      0x7F,
      1,
      2,
    ]);
    expect(RawProtobuf.tryDecode(evil), isNull);
    expect(() => SparkplugCodec.decode(evil), throwsFormatException);
  });

  test('Sparkplug with wrong wire types or huge timestamps', () {
    expect(() => SparkplugCodec.decode(b([0x10, 0x01])), throwsFormatException);
    expect(
      () => SparkplugCodec.decode(b([0x0A, 0x01, 0x41])),
      throwsFormatException,
    );
    // Timestamp in nanoseconds: shown raw, not a crash.
    final ns = SparkplugCodec.encode(
      timestamp: 1700000000000000000,
      metrics: [],
    );
    expect(
      SparkplugCodec.decode(ns).toJson()['timestamp'],
      1700000000000000000,
    );

    // A bad Sparkplug message is still stored, as binary.
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('spBv1.0/G/NDATA/E', [0x10, 0x01]));
    expect(s.tree.find('spBv1.0/G/NDATA/E')!.hasValue, isTrue);
    s.dispose();
  });

  test('natural sort stays consistent with very long numbers', () {
    final t = TopicTree();
    for (final x in [
      '10',
      '5',
      '19999999999999999999',
      '007',
      '7',
      'a2',
      'a10',
    ]) {
      t.add(rec('dev/$x', [49]));
    }
    t.setExpandedAll(true);
    expect(t.visibleNodes().where((n) => n.depth == 1).map((n) => n.name), [
      '5',
      '7',
      '007',
      '10',
      '19999999999999999999',
      'a2',
      'a10',
    ]);
    for (final x in [
      '10',
      '5',
      '19999999999999999999',
      '007',
      '7',
      'a2',
      'a10',
    ]) {
      t.remove('dev/$x');
    }
    expect(t.topicCount, 0);
    expect(t.find('dev'), isNull);
  });

  test('formatting and JSON path edge cases', () {
    expect(Fmt.compact(999999), '1.0M');
    expect(Fmt.compact(999.97), '1.0k');
    expect(Fmt.compact(9999.6), '10k');
    expect(Fmt.compact(1500), '1.5k');
    expect(Fmt.compact(42), '42');
    expect(Fmt.number(-0.00001), '0');
    expect(
      JsonPath.get({
        'v': [1],
      }, 'v[99999999999999999999]'),
      isNull,
    );
    expect(
      () => PayloadCodec.encode(
        '{"metrics": {"a": 1}, "seq": "1"}',
        PayloadEncoding.sparkplug,
      ),
      throwsFormatException,
    );
  });

  test('large diffs stay within the line cap', () {
    final a = List.generate(TextDiff.maxLines, (i) => 'line $i').join('\n');
    final c = a.replaceFirst('line 500', 'LINE 500');
    final d = TextDiff.lines(a, c);
    expect(d.where((l) => l.op != DiffOp.same).length, 2);
  });

  test('copies get their own auto-generated client id', () {
    final p = ConnectionProfile(host: 'h');
    expect(p.copy(newIdentity: true).clientId, isNot(p.clientId));
    final custom = ConnectionProfile(host: 'h', clientId: 'plc-gateway');
    expect(custom.copy(newIdentity: true).clientId, 'plc-gateway');
    expect(p.copy().clientId, p.clientId);
  });

  test('one corrupt stored profile does not drop the others', () async {
    final good = ConnectionProfile(name: 'Good', host: 'h').toJson();
    SharedPreferences.setMockInitialValues({
      'profiles.v1': jsonEncode([
        {
          'id': 'x',
          'subscriptions': [
            {'filter': null},
          ],
        },
        good,
      ]),
    });
    final store = ProfileStore(
      await SharedPreferences.getInstance(),
      MemorySecretStore(),
    );
    await store.load();
    expect(store.profiles.map((p) => p.name), ['Good']);
  });

  test('request leaves the user\'s own subscription alone', () async {
    FakeTransport.created.clear();
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        subscriptions: [SubscriptionSpec(filter: 'resp/1')],
      ),
      transportFactory: FakeTransport.factory,
    );
    await s.connect();
    final t = FakeTransport.created.single;
    final f = s.request(
      PublishRequest(topic: 'svc', payload: b([1]), responseTopic: 'resp/1'),
      timeout: const Duration(milliseconds: 50),
    );
    await expectLater(f, throwsA(anything));
    expect(t.unsubscribed, isEmpty);
    expect(t.subscribed.map((e) => e.filter), ['resp/1']);
    s.dispose();
  });
}
