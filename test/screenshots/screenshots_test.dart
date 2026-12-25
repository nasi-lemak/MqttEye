// Renders the main screens with real fonts into docs/screenshots.
//
//   MQTTEYE_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
@Tags(['screenshots'])
library;

import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_transport.dart';

final enabled = Platform.environment['MQTTEYE_SCREENSHOTS'] == '1';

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
  await loadFont('MaterialIcons', ['$fonts/MaterialIcons-Regular.otf']);
  final mono =
      Platform.environment['MQTTEYE_MONO_FONT'] ??
      '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf';
  await loadFont('monospace', [mono]);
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

void main() {
  const size = Size(390, 844);

  Future<(BrokerSession, SessionManager)> boot(
    WidgetTester tester, {
    Size logical = size,
    double dpr = 3,
    double textScale = 1,
    ThemeMode theme = ThemeMode.dark,
  }) async {
    await loadFonts();
    tester.view.physicalSize = logical * dpr;
    tester.view.devicePixelRatio = dpr;
    addTearDown(tester.view.reset);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs)..themeMode = theme;
    final store = ProfileStore(prefs, MemorySecretStore());
    final home = ConnectionProfile(
      name: 'Home Assistant',
      host: 'homeassistant.local',
      username: 'mqtt',
      dashboard: [
        DashboardTile(
          type: TileType.value,
          title: 'Living room',
          topic: 'home/livingroom/temperature',
          unit: '°C',
        ),
        DashboardTile(
          type: TileType.gauge,
          title: 'Kitchen humidity',
          topic: 'zigbee2mqtt/kitchen_sensor',
          field: 'humidity',
          unit: '%',
          color: 0xFF00B8D9,
        ),
        DashboardTile(
          type: TileType.toggle,
          title: 'Living room lamp',
          topic: 'home/livingroom/lamp/state',
          field: 'state',
          commandTopic: 'home/livingroom/lamp/set',
          color: 0xFFF5A623,
        ),
        DashboardTile(
          type: TileType.slider,
          title: 'Brightness',
          topic: 'home/livingroom/lamp/state',
          field: 'brightness',
          commandTopic: 'home/livingroom/lamp/set',
          payload: '{"brightness": {{value}}}',
          max: 254,
          color: 0xFFF5A623,
        ),
        DashboardTile(
          type: TileType.chart,
          title: 'Press pressure',
          topic: 'factory/line1/press/pressure',
          unit: 'bar',
          wide: true,
          color: 0xFF7B61FF,
        ),
        DashboardTile(
          type: TileType.value,
          title: 'Press state',
          topic: 'factory/line1/press/state',
        ),
        DashboardTile(
          type: TileType.button,
          title: 'Garage door',
          topic: 'home/garage/door/set',
          payload: 'TOGGLE',
          color: 0xFFE5484D,
        ),
      ],
      templates: [
        PublishTemplate(
          name: 'Lamp on',
          topic: 'home/livingroom/lamp/set',
          payload: '{"state": "ON"}',
          encoding: 1,
        ),
      ],
      subscriptions: [
        SubscriptionSpec(filter: '#'),
        SubscriptionSpec(filter: r'$SYS/#'),
      ],
      lastConnected: DateTime.now(),
    );
    await store.save(home);
    await store.save(
      ConnectionProfile(
        name: 'Factory (TLS)',
        host: 'mqtt.plant.example.com',
        port: 8883,
        protocol: MqttProtocol.tls,
        version: MqttVersion.v5,
        color: 0xFFF5A623,
        lastConnected: DateTime.now().subtract(const Duration(hours: 5)),
      ),
    );
    await store.save(
      ConnectionProfile(
        name: 'EMQX Cloud',
        host: 'broker.emqx.io',
        port: 8084,
        protocol: MqttProtocol.wss,
        version: MqttVersion.v5,
        color: 0xFF7B61FF,
      ),
    );
    final sessions = SessionManager(
      store,
      settings,
      transportFactory: FakeTransport.factory,
    );
    final s = sessions.sessionFor(home);
    await tester.runAsync(s.connect);
    seed(s);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: sessions),
        ],
        child: const MqttEyeApp(enableShortcuts: false),
      ),
    );
    await tester.pumpAndSettle();
    return (s, sessions);
  }

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screenshots/$name.png'),
    );
  }

  testWidgets('screenshots', (tester) async {
    final (s, sessions) = await boot(tester);
    await shot(tester, '01_connections');

    await tester.tap(find.text('Home Assistant'));
    await tester.pumpAndSettle();
    s.tree.setExpanded(s.tree.find('home')!, true);
    s.tree.setExpanded(s.tree.find('home/livingroom')!, true);
    s.tree.setExpanded(s.tree.find('home/livingroom/lamp')!, true);
    s.tree.setExpanded(s.tree.find('zigbee2mqtt')!, true);
    s.tree.setExpanded(s.tree.find('factory')!, true);
    s.tree.setExpanded(s.tree.find('factory/line1')!, true);
    s.tree.setExpanded(s.tree.find('factory/line1/press')!, true);
    s.ingest(
      rec('home/livingroom/temperature', '22.84', DateTime.now(), retain: true),
    );
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screenshots/02_topic_tree.png'),
    );
    await tester.pumpAndSettle();

    // Collapse everything but zigbee2mqtt so the sensor row is on screen.
    s.tree.setExpandedAll(false);
    s.tree.setExpanded(s.tree.find('zigbee2mqtt')!, true);
    s.ingest(rec('home/hallway/motion', 'true', DateTime.now(), retain: true));
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    await tester.tap(find.text('kitchen_sensor'));
    await tester.pumpAndSettle();
    await shot(tester, '03_topic_value');
    await tester.tap(find.text('Chart'));
    await shot(tester, '04_topic_chart');
    await tester.tap(find.text('Diff'));
    await shot(tester, '05_topic_diff');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stream'));
    await shot(tester, '06_stream');
    await tester.tap(find.text('Publish').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextField, 'Topic'),
      'home/livingroom/lamp/set',
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'Payload'),
      '{\n  "state": "ON",\n  "brightness": 200,\n  "sent_at": {{timestamp}}\n}',
    );
    await tester.tap(find.text('JSON').first);
    FocusManager.instance.primaryFocus?.unfocus();
    await shot(tester, '07_publish');
    await tester.tap(find.text('Dashboard'));
    await shot(tester, '08_dashboard');
    await tester.tap(find.text('Stats'));
    await tester.pump(const Duration(milliseconds: 300));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screenshots/09_stats.png'),
    );

    // Sparkplug B: decoded protobuf with alias names resolved from NBIRTH.
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byType(NavigationBar))).push(
      MaterialPageRoute<void>(
        builder: (_) => TopicDetailScreen(
          session: s,
          topic: 'spBv1.0/plant/NDATA/edge-press-01',
        ),
      ),
    );
    await shot(tester, '10_sparkplug');
    await tester.tap(find.text('Chart'));
    await shot(tester, '11_sparkplug_chart');

    await sessions.close(s.profile.id);
    await tester.pumpAndSettle();
  }, skip: !enabled);

  testWidgets('tablet screenshots', (tester) async {
    final (s, sessions) = await boot(
      tester,
      logical: const Size(1194, 834),
      dpr: 2,
    );
    await tester.tap(find.text('Home Assistant'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chevron_right).last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('kitchen_sensor'));
    await tester.pumpAndSettle();
    await shot(tester, '12_tablet_topics');
    await tester.tap(find.text('Stream').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('home/energy/meter').first);
    await shot(tester, '13_tablet_stream');
    await sessions.close(s.profile.id);
    await tester.pumpAndSettle();
  }, skip: !enabled);

  // Small phone, large system font, landscape and light theme.
  for (final (tag, logical, scale, theme) in [
    ('small_light', const Size(320, 640), 1.0, ThemeMode.light),
    ('largetext_dark', const Size(390, 844), 2.0, ThemeMode.dark),
    ('landscape_light', const Size(844, 390), 1.0, ThemeMode.light),
  ]) {
    testWidgets('layout matrix $tag', (tester) async {
      final errors = <String>[];
      final old = FlutterError.onError;
      FlutterError.onError = (d) => errors.add(d.exceptionAsString());
      final (s, sessions) = await boot(
        tester,
        logical: logical,
        dpr: 2,
        textScale: scale,
        theme: theme,
      );
      Future<void> snap(String n) async {
        await tester.pump(const Duration(milliseconds: 1200));
        await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile(
            '../../${Platform.environment['MQTTEYE_SHOT_DIR'] ?? 'docs/screenshots'}/${tag}_$n.png',
          ),
        );
        for (final e in errors) {
          // ignore: avoid_print
          print('LAYOUT $tag $n: ${e.split('\n').first}');
        }
        errors.clear();
      }

      await snap('connections');
      await tester.tap(find.text('Home Assistant'));
      await tester.pumpAndSettle();
      s.tree.setExpandedAll(true);
      await snap('topics');
      for (final (i, n) in [
        'stream',
        'publish',
        'dashboard',
        'stats',
      ].indexed) {
        final x = logical.width >= 840
            ? null
            : find.byType(NavigationDestination).at(i + 1);
        if (x == null) break;
        await tester.tap(x);
        await snap(n);
      }
      FlutterError.onError = old;
      await sessions.close(s.profile.id);
      await tester.pumpAndSettle();
    }, skip: !enabled);
  }
}
