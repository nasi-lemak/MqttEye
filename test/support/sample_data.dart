// Real fonts and a realistic data set for tests that look at whole screens.
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';

Future<void> loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final p in paths) {
    final bytes = File(p).readAsBytesSync();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> loadFonts() async {
  final flutterRoot =
      Platform.environment['FLUTTER_ROOT'] ??
      File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final fonts = '$flutterRoot/bin/cache/artifacts/material_fonts';
  await loadFont('Roboto', [
    '$fonts/Roboto-Regular.ttf',
    '$fonts/Roboto-Medium.ttf',
    '$fonts/Roboto-Bold.ttf',
  ]);
  await loadFont('Plex Sans', [
    for (final w in ['Regular', 'Medium', 'SemiBold'])
      'assets/fonts/IBMPlexSans-$w.ttf',
  ]);
  await loadFont('Plex Mono', [
    for (final w in ['Regular', 'SemiBold']) 'assets/fonts/IBMPlexMono-$w.ttf',
  ]);
  await loadFont('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
  final mono =
      Platform.environment['MQTTEYE_MONO_FONT'] ??
      '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf';
  if (File(mono).existsSync()) await loadFont('monospace', [mono]);
  // Chinese shows as boxes of the right size where this is missing.
  const chinese = '/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc';
  if (File(chinese).existsSync()) await loadFont('Chinese', [chinese]);
}

int _id = 0;
MqttMessageRecord rec(
  String topic,
  Object payload,
  DateTime at, {
  bool retain = false,
  int qos = 0,
}) {
  final bytes = payload is Uint8List
      ? payload
      : Uint8List.fromList(
          utf8.encode(payload is String ? payload : jsonEncode(payload)),
        );
  return MqttMessageRecord(
    id: ++_id,
    topic: topic,
    payload: bytes,
    qos: qos,
    retain: retain,
    timestamp: at,
  );
}

/// Fills [s] with a realistic smart-home / industrial data set.
void seed(BrokerSession s) {
  final now = DateTime.now();
  final r = Random(7);
  for (var i = 60; i >= 0; i--) {
    final t = now.subtract(Duration(seconds: i * 20));
    final phase = i / 8.0;
    s.ingest(
      rec(
        'home/livingroom/temperature',
        (21.5 + sin(phase) * 1.4 + r.nextDouble() * 0.2).toStringAsFixed(2),
        t,
        retain: true,
      ),
    );
    s.ingest(
      rec(
        'zigbee2mqtt/kitchen_sensor',
        {
          'temperature': double.parse(
            (23 + cos(phase) * 1.2 + r.nextDouble() * 0.3).toStringAsFixed(1),
          ),
          'humidity': 48 + (sin(phase * 0.7) * 6).round(),
          'battery': 87,
          'linkquality': 120 + r.nextInt(40),
          'voltage': 2995,
        },
        t.add(const Duration(seconds: 3)),
        retain: true,
      ),
    );
    if (i % 3 == 0) {
      s.ingest(
        rec(
          'factory/line1/press/pressure',
          (4.2 + sin(phase * 2) * 0.4).toStringAsFixed(3),
          t,
          qos: 1,
        ),
      );
      s.ingest(
        rec(
          'factory/line1/press/state',
          i % 12 == 0 ? 'IDLE' : 'RUNNING',
          t,
          retain: true,
        ),
      );
    }
  }
  final base = now.subtract(const Duration(minutes: 3));
  // Sparkplug B edge node with a birth certificate and alias-only data.
  s.ingest(
    rec(
      'spBv1.0/plant/NBIRTH/edge-press-01',
      SparkplugCodec.encode(
        timestamp: now.millisecondsSinceEpoch,
        seq: 0,
        metrics: [
          SparkplugMetric(
            name: 'Hydraulics/Pressure',
            alias: 1,
            datatype: 10,
            value: 182.4,
          ),
          SparkplugMetric(
            name: 'Hydraulics/OilTemp',
            alias: 2,
            datatype: 9,
            value: 47.5,
          ),
          SparkplugMetric(
            name: 'Cycle/Count',
            alias: 3,
            datatype: 7,
            value: 18231,
          ),
          SparkplugMetric(
            name: 'State/Running',
            alias: 4,
            datatype: 11,
            value: true,
          ),
          SparkplugMetric(
            name: 'Node Control/Rebirth',
            alias: 5,
            datatype: 11,
            value: false,
          ),
        ],
      ),
      base,
    ),
  );
  for (var i = 0; i < 12; i++) {
    s.ingest(
      rec(
        'spBv1.0/plant/NDATA/edge-press-01',
        SparkplugCodec.encode(
          timestamp: now.millisecondsSinceEpoch,
          seq: i + 1,
          metrics: [
            SparkplugMetric(
              alias: 1,
              datatype: 10,
              value: 180 + sin(i / 2) * 6,
            ),
            SparkplugMetric(alias: 3, datatype: 7, value: 18231 + i * 3),
          ],
        ),
        base.add(Duration(seconds: 15 * i)),
      ),
    );
  }
  s.ingest(
    rec(
      'home/livingroom/lamp/state',
      {'state': 'ON', 'brightness': 180},
      base,
      retain: true,
    ),
  );
  s.ingest(
    rec(
      'home/livingroom/lamp/state',
      {'state': 'ON', 'brightness': 254, 'color_temp': 370},
      now,
      retain: true,
    ),
  );
  s.ingest(rec('home/hallway/motion', 'false', base, retain: true));
  s.ingest(
    rec(
      'home/garage/door',
      {'open': false, 'since': '07:42'},
      base,
      retain: true,
    ),
  );
  s.ingest(
    rec(
      'home/energy/meter',
      {
        'power_w': 412.6,
        'total_kwh': 18231.4,
        'phase': [230.1, 229.8, 231.0],
      },
      now,
      retain: true,
    ),
  );
  s.ingest(rec('factory/line1/press/alarm', '', base));
  s.ingest(
    rec(
      'factory/line2/robot/position',
      {'x': 120.5, 'y': -33.2, 'z': 410.0, 'tool': 'gripper'},
      now,
      qos: 1,
    ),
  );
  s.ingest(
    rec(r'$SYS/broker/version', 'mosquitto version 2.0.18', base, retain: true),
  );
  s.ingest(rec(r'$SYS/broker/uptime', '384211 seconds', now, retain: true));
  s.ingest(rec(r'$SYS/broker/clients/connected', '42', now, retain: true));
  s.ingest(
    rec(r'$SYS/broker/messages/received', '18234410', now, retain: true),
  );
  s.ingest(rec(r'$SYS/broker/subscriptions/count', '317', now, retain: true));
  s.ingest(
    rec('devices/tracker-07/gps', {
      'lat': 52.52008,
      'lon': 13.40495,
      'speed': 0,
    }, now),
  );
  s.ingest(
    rec(
      'devices/cam-2/snapshot',
      Uint8List.fromList([
        0x89,
        0x50,
        0x4e,
        0x47,
        0x0d,
        0x0a,
        0x1a,
        0x0a,
        0,
        0,
        0,
        0x0d,
      ]),
      now,
    ),
  );
}
