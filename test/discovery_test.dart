import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/devices_screen.dart';
import 'package:mqtteye/core/discovery.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';

var _id = 0;
void put(TopicTree t, String topic, Object json) => t.add(
  MqttMessageRecord(
    id: ++_id,
    topic: topic,
    payload: Uint8List.fromList(utf8.encode(jsonEncode(json))),
    qos: 0,
    retain: true,
    timestamp: DateTime.now(),
  ),
);

void main() {
  test('value template fields', () {
    expect(
      Discovery.templateField('{{ value_json.temperature }}'),
      'temperature',
    );
    expect(
      Discovery.templateField("{{ value_json['sensor'].temp | round(1) }}"),
      'sensor.temp',
    );
    expect(Discovery.templateField('{{value_json.l[0]}}'), 'l[0]');
    expect(Discovery.templateField('{{ value }}'), '');
    expect(Discovery.templateField(null), '');
  });

  test('Home Assistant discovery with abbreviations and ~ base', () {
    final t = TopicTree();
    final dev = {
      'ids': ['kitchen1'],
      'name': 'Kitchen',
      'mf': 'Acme',
      'mdl': 'K1',
    };
    put(t, 'homeassistant/sensor/kitchen1/temp/config', {
      '~': 'home/kitchen',
      'name': 'Temperature',
      'stat_t': '~/state',
      'val_tpl': '{{ value_json.temperature }}',
      'unit_of_meas': '°C',
      'uniq_id': 'k1t',
      'dev': dev,
    });
    put(t, 'homeassistant/light/kitchen1/lamp/config', {
      'name': 'Lamp',
      'schema': 'json',
      'stat_t': 'home/kitchen/lamp',
      'cmd_t': 'home/kitchen/lamp/set',
      'uniq_id': 'k1l',
      'dev': dev,
    });
    put(t, 'homeassistant/switch/kitchen1/fan/config', {
      'name': 'Fan',
      'stat_t': 'home/kitchen/fan',
      'cmd_t': 'home/kitchen/fan/set',
      'pl_on': '1',
      'pl_off': '0',
      'dev': dev,
    });
    put(t, 'homeassistant/number/kitchen1/target/config', {
      'name': 'Target',
      'stat_t': 'home/kitchen/target',
      'cmd_t': 'home/kitchen/target/set',
      'min': 10,
      'max': 30,
      'step': 0.5,
      'dev': dev,
    });
    put(t, 'homeassistant/button/kitchen1/reboot/config', {
      'name': 'Reboot',
      'cmd_t': 'home/kitchen/cmd',
      'pl_prs': 'REBOOT',
      'dev': dev,
    });

    final devices = Discovery.scan(t);
    final d = devices.single;
    expect(d.name, 'Kitchen');
    expect(d.source, 'Home Assistant');
    expect(d.model, 'Acme K1');
    final byName = {for (final e in d.entities) e.name: e.tile};

    final temp = byName['Temperature']!;
    expect(temp.type, TileType.value);
    expect(temp.topic, 'home/kitchen/state');
    expect(temp.field, 'temperature');
    expect(temp.unit, '°C');
    expect(temp.title, 'Kitchen Temperature');

    final lamp = byName['Lamp']!;
    expect(lamp.type, TileType.toggle);
    expect(lamp.field, 'state');
    expect(lamp.onPayload, '{"state": "ON"}');
    expect(lamp.stateOn, 'ON');

    final fan = byName['Fan']!;
    expect((fan.onPayload, fan.offPayload), ('1', '0'));

    final target = byName['Target']!;
    expect(target.type, TileType.slider);
    expect((target.min, target.max, target.step), (10, 30, 0.5));

    final reboot = byName['Reboot']!;
    expect(reboot.type, TileType.button);
    expect(reboot.payload, 'REBOOT');
  });

  test('Zigbee2MQTT bridge/devices', () {
    final t = TopicTree();
    put(t, 'zigbee2mqtt/bridge/devices', [
      {
        'type': 'Coordinator',
        'ieee_address': '0x0',
        'friendly_name': 'Coordinator',
      },
      {
        'ieee_address': '0x00158d0001a2b3c4',
        'friendly_name': '0x00158d0001a2b3c4',
        'definition': {
          'vendor': 'Aqara',
          'model': 'WSDCGQ11LM',
          'description': 'Temperature and humidity sensor',
          'exposes': [
            {
              'type': 'numeric',
              'property': 'temperature',
              'access': 1,
              'unit': '°C',
              'name': 'temperature',
            },
            {
              'type': 'numeric',
              'property': 'humidity',
              'access': 1,
              'unit': '%',
              'name': 'humidity',
            },
          ],
        },
      },
      {
        'ieee_address': '0x0017880100000001',
        'friendly_name': 'Hall light',
        'definition': {
          'vendor': 'Philips',
          'model': 'LWB010',
          'exposes': [
            {
              'type': 'light',
              'features': [
                {
                  'type': 'binary',
                  'property': 'state',
                  'access': 7,
                  'value_on': 'ON',
                  'value_off': 'OFF',
                  'name': 'state',
                },
                {
                  'type': 'numeric',
                  'property': 'brightness',
                  'access': 7,
                  'value_min': 0,
                  'value_max': 254,
                  'name': 'brightness',
                },
              ],
            },
          ],
        },
      },
    ]);
    final devices = Discovery.scan(t);
    expect(devices.map((d) => d.name), [
      'Hall light',
      'Temperature and humidity sensor',
    ]);

    final sensor = devices.last;
    expect(sensor.topicNames, {
      'zigbee2mqtt/0x00158d0001a2b3c4': 'Temperature and humidity sensor',
    });
    final temp = sensor.entities.first.tile;
    expect(
      (temp.topic, temp.field, temp.unit),
      ('zigbee2mqtt/0x00158d0001a2b3c4', 'temperature', '°C'),
    );

    final light = devices.first;
    expect(light.topicNames, isEmpty);
    final state = light.entities.firstWhere((e) => e.name == 'State').tile;
    expect(state.type, TileType.toggle);
    expect(state.commandTopic, 'zigbee2mqtt/Hall light/set');
    expect(state.onPayload, '{"state":"ON"}');
    expect(state.stateOn, 'ON');
    final bri = light.entities.firstWhere((e) => e.name == 'Brightness').tile;
    expect(bri.type, TileType.slider);
    expect(bri.payload, '{"brightness": {{value}}}');
    expect(bri.max, 254);
  });

  test('Tasmota native discovery', () {
    final t = TopicTree();
    put(t, 'tasmota/discovery/A4CF12345678/config', {
      'ip': '192.168.1.50',
      'dn': 'Garage plug',
      'fn': ['Heater', null],
      'mac': 'A4CF12345678',
      'md': 'Sonoff POW R2',
      't': 'tasmota_345678',
      'ft': '%prefix%/%topic%/',
      'tp': ['cmnd', 'stat', 'tele'],
      'rl': [1, 0, 0, 0],
    });
    put(t, 'tasmota/discovery/A4CF12345678/sensors', {
      'sn': {
        'Time': '2026-01-01T00:00:00',
        'ENERGY': {'Power': 12, 'Voltage': 230, 'Total': 1.5},
        'TempUnit': 'C',
      },
      'ver': 1,
    });
    final d = Discovery.scan(t).single;
    expect(d.name, 'Garage plug');
    expect(d.topicNames['tele/tasmota_345678'], 'Garage plug');
    final relay = d.entities.first.tile;
    expect(relay.type, TileType.toggle);
    expect(relay.title, 'Heater');
    expect(relay.topic, 'stat/tasmota_345678/POWER');
    expect(relay.commandTopic, 'cmnd/tasmota_345678/POWER');
    final power = d.entities.firstWhere((e) => e.name == 'ENERGY Power').tile;
    expect(
      (power.topic, power.field, power.unit),
      ('tele/tasmota_345678/SENSOR', 'ENERGY.Power', 'W'),
    );
  });

  test('toggle state values can differ from command payloads', () {
    final tile = DashboardTile(
      type: TileType.toggle,
      topic: 'x',
      field: 'state',
      onPayload: '{"state": "ON"}',
      offPayload: '{"state": "OFF"}',
      stateOn: 'ON',
      stateOff: 'OFF',
    );
    MqttMessageRecord m(String p) => MqttMessageRecord(
      id: 1,
      topic: 'x',
      payload: Uint8List.fromList(utf8.encode(p)),
      qos: 0,
      retain: false,
      timestamp: DateTime.now(),
    );
    expect(tile.isOn(m('{"state": "ON"}')), isTrue);
    expect(tile.isOn(m('{"state": "OFF"}')), isFalse);
    expect(DashboardTile.fromJson(tile.toJson()).stateOn, 'ON');
  });

  testWidgets('devices screen adds tiles and names', (tester) async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h', subscriptions: [], dashboard: []),
    );
    put(s.tree, 'zigbee2mqtt/bridge/devices', [
      {
        'ieee_address': '0xabcdef0123456789',
        'friendly_name': '0xabcdef0123456789',
        'definition': {
          'description': 'Motion sensor',
          'exposes': [
            {
              'type': 'binary',
              'property': 'occupancy',
              'access': 1,
              'name': 'occupancy',
            },
            {
              'type': 'numeric',
              'property': 'battery',
              'access': 1,
              'unit': '%',
              'name': 'battery',
            },
          ],
        },
      },
    ]);
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => DevicesScreen(session: s)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('Motion sensor'), findsOneWidget);
    await tester.tap(find.text('Battery'));
    await tester.pump();
    await tester.tap(find.text('Add 1 tile'));
    await tester.pumpAndSettle();
    expect(s.tiles.single.field, 'occupancy');
    expect(s.nameOf('zigbee2mqtt/0xabcdef0123456789'), 'Motion sensor');
    s.dispose();
  });
}
