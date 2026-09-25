import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/dashboard_tab.dart';

MqttMessageRecord rec(String topic, String p) => MqttMessageRecord(
  id: DateTime.now().microsecondsSinceEpoch,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(p)),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  test('value × scale + offset, only for display tiles', () {
    final c2f = DashboardTile(
      type: TileType.value,
      topic: 't',
      field: 'temp',
      scale: 1.8,
      offset: 32,
    );
    expect(c2f.numeric(rec('t', '{"temp": 20}')), closeTo(68, 1e-9));
    expect(c2f.isConverted, isTrue);
    expect(
      c2f.allSeries.single.valueOf(rec('t', '{"temp": 100}')),
      closeTo(212, 1e-9),
    );

    final slider = DashboardTile(type: TileType.slider, topic: 't', scale: 10);
    expect(slider.numeric(rec('t', '5')), 5);
    expect(slider.isConverted, isFalse);
  });

  test('decimals and JSON round trip', () {
    final t = DashboardTile(
      type: TileType.gauge,
      scale: 0.001,
      offset: -1,
      decimals: 2,
    );
    expect(t.formatNumber(3.14159), '3.14');
    expect(DashboardTile(type: TileType.value).formatNumber(2.5), '2.5');
    final back = DashboardTile.fromJson(t.toJson());
    expect((back.scale, back.offset, back.decimals), (0.001, -1, 2));
    final plain = DashboardTile.fromJson(
      DashboardTile(type: TileType.value).toJson(),
    );
    expect((plain.scale, plain.offset, plain.decimals), (1, 0, null));
    final ref = SeriesRef.fromJson(
      SeriesRef(topic: 'a', scale: 2, offset: 1).toJson(),
    );
    expect((ref.scale, ref.offset), (2, 1));
  });

  testWidgets('value tile shows the converted number', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        dashboard: [
          DashboardTile(
            type: TileType.value,
            title: 'Battery',
            topic: 'adc',
            scale: 0.001,
            decimals: 2,
            unit: 'V',
          ),
        ],
      ),
    );
    s.ingest(rec('adc', '3712'));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardTab(session: s)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('3.71'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
