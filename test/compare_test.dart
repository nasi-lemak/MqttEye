import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/compare_screen.dart';
import 'package:mqtteye/ui/widgets/value_chart.dart';

import 'fake_transport.dart';

int _id = 0;
MqttMessageRecord rec(String topic, String payload, DateTime at) =>
    MqttMessageRecord(
      id: ++_id,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(payload)),
      qos: 0,
      retain: false,
      timestamp: at,
    );

BrokerSession seeded() {
  final s = BrokerSession(
    profile: ConnectionProfile(host: 'h'),
    transportFactory: FakeTransport.factory,
  );
  final now = DateTime.now();
  for (var i = 0; i < 10; i++) {
    final t = now.subtract(Duration(minutes: 10 - i));
    s.ingest(rec('room/a', '${20 + i}', t));
    s.ingest(rec('room/b', jsonEncode({'temp': 30 - i, 'hum': 40}), t));
  }
  return s;
}

void main() {
  test('buildSeries extracts values per topic/field and window', () {
    final s = seeded();
    final series = buildSeries(s, [
      SeriesRef(topic: 'room/a'),
      SeriesRef(topic: 'room/b', field: 'temp'),
      SeriesRef(topic: 'missing'),
    ]);
    expect(series.map((x) => x.points.length), [10, 10, 0]);
    expect(series[1].points.first.value, 30);
    expect(series[0].color, isNot(series[1].color));
    final recent = buildSeries(s, [
      SeriesRef(topic: 'room/a'),
    ], window: const Duration(minutes: 3, seconds: 30));
    expect(recent.single.points.length, 3);
    s.dispose();
  });

  test('chart tiles keep extra series', () {
    final t = DashboardTile(
      type: TileType.chart,
      topic: 'room/a',
      series: [SeriesRef(topic: 'room/b', field: 'temp')],
    );
    final c = DashboardTile.fromJson(jsonDecode(jsonEncode(t.toJson())));
    expect(c.allSeries.map((r) => r.label), ['room/a', 'room/b › temp']);
  });

  testWidgets('compare screen plots two series and pins to dashboard', (
    tester,
  ) async {
    final s = seeded();
    await tester.pumpWidget(
      MaterialApp(
        home: CompareScreen(
          session: s,
          initial: [
            SeriesRef(topic: 'room/a'),
            SeriesRef(topic: 'room/b', field: 'temp'),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();
    final chart = tester.widget<MultiChart>(find.byType(MultiChart));
    expect(chart.series.length, 2);
    await tester.tap(find.text('Own scale each'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<MultiChart>(find.byType(MultiChart)).normalize,
      isTrue,
    );
    await tester.tap(find.byIcon(Icons.dashboard_customize_outlined));
    await tester.pump();
    expect(s.tiles.single.allSeries.length, 2);
    s.dispose();
  });
}
