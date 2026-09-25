import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/json_path.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/dashboard_tab.dart';

import 'fake_transport.dart';

MqttMessageRecord rec(String topic, String payload) => MqttMessageRecord(
  id: DateTime.now().microsecondsSinceEpoch,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(payload)),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  setUp(() => FakeTransport.created.clear());

  group('JsonPath', () {
    test('get and scalar paths', () {
      final j = {
        'a': {'b': 1},
        'l': [
          {'x': true},
          5,
        ],
        's': 'on',
      };
      expect(JsonPath.get(j, 'a.b'), 1);
      expect(JsonPath.get(j, 'l[0].x'), true);
      expect(JsonPath.get(j, 'l[1]'), 5);
      expect(JsonPath.get(j, 'missing.x'), isNull);
      expect(JsonPath.get(j, ''), j);
      expect(JsonPath.scalarPaths(j), ['a.b', 'l[0].x', 'l[1]', 's']);
    });
  });

  group('DashboardTile', () {
    test('switch state from plain and JSON payloads', () {
      final plain = DashboardTile(type: TileType.toggle, topic: 't');
      expect(plain.isOn(rec('t', 'ON')), isTrue);
      expect(plain.isOn(rec('t', 'off')), isFalse);
      expect(plain.isOn(rec('t', '1')), isTrue);
      final json = DashboardTile(
        type: TileType.toggle,
        topic: 't',
        field: 'state',
      );
      expect(json.isOn(rec('t', '{"state": "ON", "brightness": 3}')), isTrue);
      expect(json.isOn(rec('t', '{"state": false}')), isFalse);
      expect(json.isOn(rec('t', '{"x": 1}')), isNull);
    });

    test('numeric extraction and templates', () {
      final t = DashboardTile(
        type: TileType.slider,
        topic: 'lamp',
        field: 'brightness',
        payload: '{"brightness": {{value}}}',
      );
      expect(t.numeric(rec('lamp', '{"brightness": 128}')), 128);
      expect(t.render('200'), '{"brightness": 200}');
      expect(DashboardTile(type: TileType.text).render('hi'), 'hi');
    });

    test('json round trip', () {
      final t = DashboardTile(
        type: TileType.gauge,
        topic: 'a',
        min: -10,
        max: 50,
        unit: '°C',
        color: 0xFF2BB673,
        wide: true,
      );
      final c = DashboardTile.fromJson(jsonDecode(jsonEncode(t.toJson())));
      expect(c.type, TileType.gauge);
      expect(c.min, -10);
      expect(c.unit, '°C');
      expect(c.wide, isTrue);
      expect(c.id, t.id);
    });
  });

  group('session', () {
    test('pins map to value tiles and tiles publish commands', () async {
      final s = BrokerSession(
        profile: ConnectionProfile(host: 'h'),
        transportFactory: FakeTransport.factory,
      );
      s.togglePin('a/b');
      expect(s.tiles.single.type, TileType.value);
      expect(s.isPinned('a/b'), isTrue);
      s.togglePin('a/b');
      expect(s.tiles, isEmpty);

      await s.connect();
      final sw = DashboardTile(
        type: TileType.toggle,
        topic: 'lamp/state',
        commandTopic: 'lamp/set',
        qos: 1,
      );
      s.saveTile(sw);
      s.publishFromTile(sw, sw.onPayload);
      final req = FakeTransport.created.single.publishedRequests.single;
      expect(req.topic, 'lamp/set');
      expect(utf8.decode(req.payload), 'ON');
      expect(req.qos, 1);

      s.saveTile(DashboardTile(type: TileType.button, topic: 'x'));
      s.moveTile(s.tiles.last.id, -1);
      expect(s.tiles.first.type, TileType.button);
      s.removeTile(sw.id);
      expect(s.tiles.length, 1);
      s.dispose();
    });
  });

  testWidgets('dashboard renders tiles and toggles a switch', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        dashboard: [
          DashboardTile(
            type: TileType.value,
            title: 'Temp',
            topic: 'temp',
            unit: '°C',
          ),
          DashboardTile(type: TileType.gauge, title: 'Hum', topic: 'hum'),
          DashboardTile(
            type: TileType.toggle,
            title: 'Lamp',
            topic: 'lamp',
            field: 'state',
            commandTopic: 'lamp/set',
          ),
          DashboardTile(
            type: TileType.button,
            title: 'Reboot',
            topic: 'cmd',
            payload: 'REBOOT',
          ),
        ],
      ),
      transportFactory: FakeTransport.factory,
    );
    await tester.runAsync(s.connect);
    s.ingest(rec('temp', '21.5'));
    s.ingest(rec('hum', '55'));
    s.ingest(rec('lamp', '{"state": "OFF"}'));

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardTab(session: s)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Temp'), findsOneWidget);
    expect(find.textContaining('21.5'), findsOneWidget);
    expect(find.text('55'), findsOneWidget);
    expect(find.text('Off'), findsOneWidget);

    await tester.tap(find.byType(Switch));
    await tester.pump();
    final t = FakeTransport.created.single;
    expect(t.publishedRequests.last.topic, 'lamp/set');
    expect(utf8.decode(t.publishedRequests.last.payload), 'ON');

    await tester.tap(find.text('REBOOT'));
    await tester.pump();
    expect(utf8.decode(t.publishedRequests.last.payload), 'REBOOT');
    await tester.pump(const Duration(seconds: 5));
    s.dispose();
  });

  testWidgets('tiles with confirmation ask before sending', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        dashboard: [
          DashboardTile(
            type: TileType.button,
            title: 'Garage door',
            commandTopic: 'garage/set',
            payload: 'OPEN',
            confirm: true,
          ),
        ],
      ),
      transportFactory: FakeTransport.factory,
    );
    await tester.runAsync(s.connect);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: DashboardTab(session: s)),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    final t = FakeTransport.created.single;

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    expect(find.text('Garage door?'), findsOneWidget);
    expect(find.textContaining('"OPEN" to garage/set'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(t.publishedRequests, isEmpty);

    await tester.tap(find.text('OPEN'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(t.publishedRequests.single.topic, 'garage/set');
    await tester.pump(const Duration(seconds: 5));
    s.dispose();
  });

  test('confirm flag survives JSON', () {
    final tile = DashboardTile(type: TileType.button, confirm: true);
    expect(DashboardTile.fromJson(tile.toJson()).confirm, isTrue);
    expect(
      DashboardTile.fromJson(DashboardTile(type: TileType.button).toJson())
          .confirm,
      isFalse,
    );
  });
}
