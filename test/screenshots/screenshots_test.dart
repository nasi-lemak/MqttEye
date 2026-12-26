// Renders the main screens with real fonts into docs/screenshots.
//
//   MQTTEYE_SCREENSHOTS=1 flutter test test/screenshots --update-goldens
@Tags(['screenshots'])
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/ui/screens/session_screen.dart';
import 'package:mqtteye/services/exporter.dart';
import 'package:mqtteye/ui/screens/export_screen.dart';
import 'package:mqtteye/ui/screens/profile_editor_screen.dart';
import 'package:mqtteye/ui/screens/settings_screen.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../fake_transport.dart';
import '../support/sample_data.dart';

final enabled = Platform.environment['MQTTEYE_SCREENSHOTS'] == '1';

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

    Navigator.of(tester.element(find.byType(NavigationBar))).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            TopicDetailScreen(session: s, topic: 'zigbee2mqtt/kitchen_sensor'),
      ),
    );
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
    await tester.tap(find.byTooltip('Payload format'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write as JSON').last);
    await tester.pumpAndSettle();
    FocusManager.instance.primaryFocus?.unfocus();
    await shot(tester, '07_publish');
    await tester.tap(find.text('Dashboard'));
    await shot(tester, '08_dashboard');
    await tester.tap(find.text('Tools'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screenshots/09_tools.png'),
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
    await tester.pageBack();
    await tester.pumpAndSettle();

    s
      ..ingest(
        rec(
          'devices/cam-2/config',
          '{"ssid":"Workshop","password":"hunter2","ip":"192.168.1.44"}',
          DateTime.now(),
        ),
      )
      ..ingest(
        rec(
          'owntracks/siti/phone',
          '{"lat":3.139,"lon":101.6869,"batt":81}',
          DateTime.now(),
        ),
      );
    Navigator.of(tester.element(find.byType(NavigationBar))).push(
      MaterialPageRoute<void>(
        builder: (_) => ExportScreen(
          source: ExportSource.messages(
            s.stream.toList().reversed.take(12).toList(),
            name: 'Home Assistant',
          ),
          formats: const [ExportFormat.json, ExportFormat.csv],
          directory: Directory.systemTemp.createTempSync('mqtteye'),
        ),
      ),
    );
    // The preview is prepared in another isolate.
    for (var i = 0; i < 50; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump(const Duration(milliseconds: 400));
      if (find.textContaining('Hidden in').evaluate().isNotEmpty) break;
    }
    await shot(tester, '17_export');

    await sessions.close(s.profile.id);
    await tester.pumpAndSettle();
  }, skip: !enabled);

  testWidgets('first run, editor and settings', (tester) async {
    await loadFonts();
    tester.view.physicalSize = size * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs)..themeMode = ThemeMode.light;
    final store = ProfileStore(prefs, MemorySecretStore());
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider(
            create: (_) => SessionManager(store, settings),
          ),
        ],
        child: const MqttEyeApp(enableShortcuts: false),
      ),
    );
    await tester.pumpAndSettle();
    await shot(tester, '14_welcome');
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    nav.push(
      MaterialPageRoute<void>(builder: (_) => const ProfileEditorScreen()),
    );
    await shot(tester, '15_editor');
    nav.pop();
    nav.push(MaterialPageRoute<void>(builder: (_) => const SettingsScreen()));
    await shot(tester, '16_settings');
  }, skip: !enabled);

  testWidgets('tablet screenshots', (tester) async {
    final (s, sessions) = await boot(
      tester,
      logical: const Size(1194, 834),
      dpr: 2,
    );
    await tester.tap(find.text('Home Assistant'));
    await tester.pumpAndSettle();
    s.view.showInTree('zigbee2mqtt/kitchen_sensor', WorkspaceTab.topics);
    await tester.pumpAndSettle();
    await tester.pumpAndSettle();
    await shot(tester, '12_tablet_topics');
    await tester.tap(find.text('Stream').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('home/energy/meter').first);
    await shot(tester, '13_tablet_stream');
    await sessions.close(s.profile.id);
    await tester.pumpAndSettle();
  }, skip: !enabled);
}
