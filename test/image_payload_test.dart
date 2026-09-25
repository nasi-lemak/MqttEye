import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/image_sniffer.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/dashboard_tab.dart';
import 'package:mqtteye/ui/widgets/payload_view.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A valid 1×1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
);

MqttMessageRecord rec(String topic, List<int> p) => MqttMessageRecord(
  id: 1,
  topic: topic,
  payload: Uint8List.fromList(p),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  test('detects raw and base64 images', () {
    expect(ImageSniffer.detect(png)!.format, 'PNG');
    expect(
      ImageSniffer.detect(Uint8List.fromList([0xFF, 0xD8, 0xFF, 0xE0, 1, 2]))!
          .format,
      'JPEG',
    );
    expect(
      ImageSniffer.format(Uint8List.fromList(utf8.encode('GIF89a......'))),
      'GIF',
    );
    expect(
      ImageSniffer.format(
        Uint8List.fromList([
          ...utf8.encode('RIFF'),
          0,
          0,
          0,
          0,
          ...utf8.encode('WEBPVP8 '),
        ]),
      ),
      'WebP',
    );

    final b64 = ImageSniffer.detect(
      Uint8List.fromList(utf8.encode(base64Encode(png))),
    )!;
    expect((b64.format, b64.base64), ('PNG', true));
    expect(b64.bytes, png);
    final uri = ImageSniffer.detect(
      Uint8List.fromList(
        utf8.encode('data:image/png;base64,${base64Encode(png)}'),
      ),
    );
    expect(uri?.format, 'PNG');

    expect(
      ImageSniffer.detect(Uint8List.fromList(utf8.encode('BM hello there'))),
      isNull,
    );
    expect(
      ImageSniffer.detect(Uint8List.fromList(utf8.encode('{"a": 1}'))),
      isNull,
    );
  });

  test('binary preview names the image', () {
    final bytes = Uint8List.fromList(png);
    expect(
      PayloadCodec.preview(PayloadCodec.decode(bytes), bytes),
      startsWith('[PNG image'),
    );
  });

  testWidgets('payload view and image tile show pictures', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(
          home: Scaffold(body: PayloadView(message: rec('cam', png))),
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.textContaining('PNG image'), findsOneWidget);

    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        dashboard: [
          DashboardTile(type: TileType.image, title: 'Door cam', topic: 'cam'),
        ],
      ),
    );
    s.ingest(rec('cam', png));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardTab(session: s)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Door cam'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
