import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/compare_screen.dart';
import 'package:mqtteye/ui/widgets/value_chart.dart';

var _id = 0;
MqttMessageRecord rec(String topic, String p, DateTime t) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(p)),
  qos: 0,
  retain: false,
  timestamp: t,
);

void main() {
  test('downsampling keeps spikes, order and the latest value', () {
    final t0 = DateTime(2026);
    final pts = [
      for (var i = 0; i < 10000; i++)
        ChartPoint(
          t0.add(Duration(seconds: i)),
          i == 4321 ? 999 : (i % 7).toDouble(),
        ),
    ];
    final d = MultiChart.downsample(pts);
    expect(d.length, lessThanOrEqualTo(MultiChart.maxDrawnPoints + 1));
    expect(d.map((p) => p.value), contains(999));
    expect(d.last, same(pts.last));
    for (var i = 1; i < d.length; i++) {
      expect(d[i].time.isBefore(d[i - 1].time), isFalse);
    }
    final short = pts.sublist(0, 10);
    expect(MultiChart.downsample(short), same(short));
  });

  test('series points are cached until the topic changes', () {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    final t0 = DateTime(2026);
    for (var i = 0; i < 5; i++) {
      s.ingest(rec('temp', '$i', t0.add(Duration(seconds: i))));
    }
    s.ingest(rec('other', 'x', t0));
    final refs = [SeriesRef(topic: 'temp')];
    final a = buildSeries(s, refs).single.points;
    s.ingest(rec('other', 'y', t0)); // traffic on another, existing topic
    expect(buildSeries(s, refs).single.points, same(a));
    s.ingest(rec('temp', '9', t0.add(const Duration(seconds: 9))));
    final b = buildSeries(s, refs).single.points;
    expect(b.length, 6);
    expect(b.last.value, 9);
    s.dispose();
  });
}
