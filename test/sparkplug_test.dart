import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/protobuf.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';

import 'fake_transport.dart';

void main() {
  group('protobuf', () {
    test('raw decode of nested message, strings and numbers', () {
      final inner = ProtoWriter()
        ..string(1, 'sensor-7')
        ..varint(2, 300);
      final w = ProtoWriter()
        ..varint(1, 150)
        ..message(2, inner)
        ..string(3, 'hello')
        ..varint(4, 1)
        ..varint(4, 2)
        ..double_(5, 21.5)
        ..bytes(6, [0, 255, 7]);
      final m = RawProtobuf.tryDecode(w.toBytes())!;
      expect(m['1'], 150);
      expect(m['2'], {'1': 'sensor-7', '2': 300});
      expect(m['3'], 'hello');
      expect(m['4'], [1, 2]);
      expect(m['5'], 21.5);
      expect(m['6'], '0x00ff07');
    });

    test('rejects garbage', () {
      expect(RawProtobuf.tryDecode(Uint8List.fromList([0xff, 0xff])), isNull);
      expect(RawProtobuf.tryDecode(Uint8List(0)), isNull);
    });

    test('render as Protobuf format', () {
      final w = ProtoWriter()..varint(1, 42);
      expect(
        PayloadCodec.render(w.toBytes(), PayloadFormat.protobuf),
        '{\n  "1": 42\n}',
      );
    });
  });

  group('Sparkplug B', () {
    test('topic parsing', () {
      final t = SparkplugTopic.parse('spBv1.0/plant/DDATA/edge1/press')!;
      expect(t.group, 'plant');
      expect(t.messageType, 'DDATA');
      expect(t.edgeNode, 'edge1');
      expect(t.device, 'press');
      expect(SparkplugTopic.parse('spBv1.0/STATE/host1')!.isState, isTrue);
      expect(SparkplugTopic.parse('home/x'), isNull);
    });

    test('encode/decode round trip with typed values', () {
      final bytes = SparkplugCodec.encode(
        timestamp: 1700000000000,
        seq: 4,
        metrics: [
          SparkplugMetric(name: 'Temperature', datatype: 10, value: 21.5),
          SparkplugMetric(name: 'Count', datatype: 3, value: -5),
          SparkplugMetric(name: 'Running', value: true),
          SparkplugMetric(name: 'Mode', value: 'AUTO'),
          SparkplugMetric(name: 'Big', datatype: 4, value: -9000000000),
          SparkplugMetric(name: 'Ratio', datatype: 9, value: 0.5),
          SparkplugMetric(name: 'Missing', datatype: 10, isNull: true),
        ],
      );
      final p = SparkplugCodec.decode(bytes);
      expect(p.seq, 4);
      expect(p.timestamp, 1700000000000);
      final j = p.toJson();
      expect(j['metrics'], {
        'Temperature': 21.5,
        'Count': -5,
        'Running': true,
        'Mode': 'AUTO',
        'Big': -9000000000,
        'Ratio': 0.5,
        'Missing': null,
      });
      expect((j['types'] as Map)['Count'], 'Int32');
    });

    test('aliases from BIRTH resolve names in DATA', () {
      final reg = SparkplugAliasRegistry();
      final birth = SparkplugCodec.encode(
        seq: 0,
        metrics: [
          SparkplugMetric(name: 'Pressure', alias: 7, datatype: 10, value: 1.0),
        ],
      );
      final data = SparkplugCodec.encode(
        seq: 1,
        metrics: [
          SparkplugMetric(alias: 7, datatype: 10, value: 4.2),
          SparkplugMetric(alias: 9, datatype: 10, value: 1.0),
        ],
      );
      reg.decode(SparkplugTopic.parse('spBv1.0/g/NBIRTH/e')!, birth);
      final p = reg.decode(
        SparkplugTopic.parse('spBv1.0/g/DDATA/e/dev')!,
        data,
      );
      expect(p.metrics[0].key, 'Pressure');
      expect(p.metrics[1].key, 'alias:9');
    });

    test('publish encoding from JSON', () {
      final bytes = PayloadCodec.encode(
        '{"seq": 2, "metrics": {"Node Control/Rebirth": true, "SetPoint": 12.5}}',
        PayloadEncoding.sparkplug,
      );
      final p = SparkplugCodec.decode(bytes);
      expect(p.seq, 2);
      expect(p.metrics.map((m) => m.value), [true, 12.5]);
      expect(
        () => PayloadCodec.encode('{"x": 1}', PayloadEncoding.sparkplug),
        throwsFormatException,
      );
    });

    test('session decodes Sparkplug messages for all views', () async {
      final s = BrokerSession(
        profile: ConnectionProfile(host: 'h'),
        transportFactory: FakeTransport.factory,
      );
      final now = DateTime.now();
      MqttMessageRecord rec(String topic, Uint8List payload) =>
          MqttMessageRecord(
            id: 1,
            topic: topic,
            payload: payload,
            qos: 0,
            retain: false,
            timestamp: now,
          );
      s.ingest(
        rec(
          'spBv1.0/plant/NBIRTH/edge1',
          SparkplugCodec.encode(
            metrics: [
              SparkplugMetric(
                name: 'Line/Speed',
                alias: 1,
                datatype: 10,
                value: 3.0,
              ),
            ],
          ),
        ),
      );
      s.ingest(
        rec(
          'spBv1.0/plant/NDATA/edge1',
          SparkplugCodec.encode(
            metrics: [SparkplugMetric(alias: 1, datatype: 10, value: 3.5)],
          ),
        ),
      );
      final m = s.tree.find('spBv1.0/plant/NDATA/edge1')!.last!;
      expect(m.decoded.decoder, 'Sparkplug B');
      expect(PayloadCodec.numericFields(m.decoded)['metrics.Line/Speed'], 3.5);
      final exported = m.toJson();
      expect(exported['encoding'], 'base64');
      expect(jsonEncode(exported['decoded']), contains('Line/Speed'));
      s.dispose();
    });
  });
}
