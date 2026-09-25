import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/custom_decoder.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/ui/screens/decoders_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

int _id = 0;
MqttMessageRecord rec(String topic, List<int> payload) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(payload),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);
MqttMessageRecord text(String topic, String s) => rec(topic, utf8.encode(s));

void main() {
  test('binary struct with scale, endianness and skip', () {
    final d = CustomDecoder(
      fields: [
        StructField(name: 'temperature', type: FieldType.i16, scale: 0.01),
        StructField(name: 'humidity', type: FieldType.u8),
        StructField(name: '', type: FieldType.skip, length: 1),
        StructField(name: 'battery', type: FieldType.u16, scale: 0.001),
        StructField(name: 'ok', type: FieldType.boolean),
        StructField(name: 'id', type: FieldType.hex, length: 2),
      ],
    );
    // -12.34 °C = -1234 = 0xFB2E, 55 %, pad, 3.3 V = 3300 = 0x0CE4, true, 0xBEEF
    final out = d.decode(
      rec('s', [0xFB, 0x2E, 55, 0, 0x0C, 0xE4, 1, 0xBE, 0xEF]),
    );
    expect(out, {
      'temperature': -12.34,
      'humidity': 55,
      'battery': 3.3,
      'ok': true,
      'id': 'beef',
    });
    // Too short for the layout.
    expect(d.decode(rec('s', [1, 2])), isNull);

    final le = CustomDecoder(
      littleEndian: true,
      fields: [StructField(name: 'v', type: FieldType.u32)],
    );
    expect(le.decode(rec('s', [1, 0, 0, 0])), {'v': 1});
    final f = CustomDecoder(
      fields: [StructField(name: 'x', type: FieldType.f32)],
    );
    final bytes = ByteData(4)..setFloat32(0, 21.5);
    expect(f.decode(rec('s', bytes.buffer.asUint8List())), {'x': 21.5});
  });

  test('binary from base64 inside JSON (LoRaWAN style)', () {
    final d = CustomDecoder(
      source: BinarySource.jsonBase64,
      sourceField: 'uplink_message.frm_payload',
      fields: [StructField(name: 'count', type: FieldType.u16)],
    );
    final m = text(
      'v3/app/devices/d1/up',
      jsonEncode({
        'uplink_message': {
          'frm_payload': base64Encode([0x01, 0x02]),
        },
      }),
    );
    expect(d.decode(m), {'count': 258});
    final hex = CustomDecoder(
      source: BinarySource.payloadHex,
      fields: [StructField(name: 'b', type: FieldType.u8)],
    );
    expect(hex.decode(text('t', '0x2A')), {'b': 42});
  });

  test('text decoders', () {
    final csv = CustomDecoder(kind: DecoderKind.delimited, names: 'temp, hum');
    expect(csv.decode(text('t', '23.5,45,OK')), {
      'temp': 23.5,
      'hum': 45,
      'field3': 'OK',
    });
    final re = CustomDecoder(
      kind: DecoderKind.regex,
      pattern: r'T=(?<temp>[\d.]+) H=(?<hum>\d+)',
    );
    expect(re.decode(text('t', 'T=21.5 H=40 ok')), {'temp': 21.5, 'hum': 40});
    expect(re.decode(text('t', 'nothing')), isNull);
    final bad = CustomDecoder(kind: DecoderKind.regex, pattern: '(');
    expect(bad.decode(text('t', 'x')), isNull);
    final kv = CustomDecoder(kind: DecoderKind.keyValue);
    expect(kv.decode(text('t', 'temp=21.5; state=on;bad')), {
      'temp': 21.5,
      'state': 'on',
    });
  });

  test(
    'session applies decoders to matching topics and re-decodes on edit',
    () {
      final s = BrokerSession(
        profile: ConnectionProfile(host: 'h'),
        transportFactory: FakeTransport.factory,
      );
      s.ingest(rec('sensors/a/raw', [0x00, 0xFA]));
      expect(s.tree.find('sensors/a/raw')!.last!.decoded.isBinary, isTrue);

      s.saveDecoder(
        CustomDecoder(
          name: 'Temp',
          topicFilter: 'sensors/+/raw',
          fields: [StructField(name: 'temp', type: FieldType.u16, scale: 0.1)],
        ),
      );
      // Existing data is re-decoded.
      final m = s.tree.find('sensors/a/raw')!.last!;
      expect(m.decoded.decoder, 'Decoder: Temp');
      expect(PayloadCodec.numericFields(m.decoded), {'temp': 25});

      // New data too; non-matching topics are untouched.
      s.ingest(rec('sensors/b/raw', [0x01, 0x00]));
      s.ingest(rec('other', [0x01, 0x00]));
      expect(s.tree.find('sensors/b/raw')!.last!.decoded.json, {'temp': 25.6});
      expect(s.tree.find('other')!.last!.decoded.decoder, isNull);

      s.removeDecoder(s.decoders.single.id);
      expect(s.tree.find('sensors/a/raw')!.last!.decoded.isBinary, isTrue);
      s.dispose();
    },
  );

  test('decoders persist in the profile', () {
    final p = ConnectionProfile(
      host: 'h',
      decoders: [
        CustomDecoder(
          kind: DecoderKind.binary,
          littleEndian: true,
          fields: [StructField(name: 'a', type: FieldType.hex, length: 3)],
        ),
      ],
    );
    final c = ConnectionProfile.fromJson(jsonDecode(jsonEncode(p.toJson())));
    expect(c.decoders.single.littleEndian, isTrue);
    expect(c.decoders.single.fields.single.length, 3);
  });

  testWidgets('editor previews against the latest message', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    s.ingest(text('meter/1', 'v=230.1;a=1.5'));
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(
          home: DecoderEditorScreen(session: s, topic: 'meter/1'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('does not fit'), findsOneWidget);
    await tester.tap(find.text('Binary struct'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Key = value').last);
    await tester.pumpAndSettle();
    final json = find.textContaining('"v": 230.1', findRichText: true);
    await tester.scrollUntilVisible(
      json,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(json, findsOneWidget);
    s.dispose();
  });
}
