import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/payload_check.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/checks_screen.dart';

var _id = 0;
MqttMessageRecord rec(String topic, String p) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(p)),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

PayloadCheck thermostat() => PayloadCheck(
  name: 'Thermostat',
  topicFilter: 'thermo/+',
  maxBytes: 100,
  fields: [
    FieldExpectation(path: 'temp', type: FieldType.number, min: -20, max: 50),
    FieldExpectation(
      path: 'mode',
      type: FieldType.string,
      allowed: 'heat, cool, off',
    ),
    FieldExpectation(path: 'note', required: false, type: FieldType.string),
  ],
);

void main() {
  test('finds missing, mistyped, out-of-range and disallowed values', () {
    final c = thermostat();
    expect(
      c.problems(rec('thermo/a', '{"temp": 21, "mode": "heat"}')),
      isEmpty,
    );
    expect(c.problems(rec('thermo/a', '{"mode": "heat"}')), ['temp: missing']);
    expect(c.problems(rec('thermo/a', '{"temp": "21", "mode": "heat"}')), [
      'temp: expected number, got text',
    ]);
    expect(c.problems(rec('thermo/a', '{"temp": 99, "mode": "auto"}')), [
      'temp: 99 is above 50',
      'mode: "auto" is not one of heat, cool, off',
    ]);
    expect(c.problems(rec('thermo/a', 'hello')), ['Not valid JSON']);
    expect(
      c
          .problems(
            rec('thermo/a', '{"temp": 1, "mode": "off", "x": "${'y' * 120}"}'),
          )
          .single,
      startsWith('Size'),
    );
    expect(c.appliesTo(rec('other', '{}')), isFalse);
  });

  test('learns required fields common to all samples', () {
    final fields = PayloadCheck.learn([
      rec('t', '{"temp": 20, "mode": "heat", "x": 1}'),
      rec('t', '{"temp": 21.5, "mode": "cool"}'),
      rec('t', 'not json'),
    ]);
    expect(
      {for (final f in fields) f.path: f.type},
      {'temp': FieldType.number, 'mode': FieldType.string},
    );
  });

  test('session counts results and remembers failing topics', () {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h', checks: [thermostat()]),
    );
    s.ingest(rec('thermo/a', '{"temp": 21, "mode": "heat"}'));
    s.ingest(rec('thermo/b', '{"temp": 80, "mode": "heat"}'));
    s.ingest(rec('elsewhere', 'x'));
    final id = s.checks.single.id;
    expect(s.checkStats[id], (2, 1));
    expect(s.checkFailures.keys, ['thermo/b']);
    expect(s.checkLog.single.problems, ['temp: 80 is above 50']);
    s.ingest(rec('thermo/b', '{"temp": 22, "mode": "heat"}'));
    expect(s.checkFailures, isEmpty, reason: 'a passing message clears it');

    final back = ConnectionProfile.fromJson(s.profile.toJson()).checks.single;
    expect(back.fields.map((f) => f.path), ['temp', 'mode', 'note']);
    expect(back.fields.first.max, 50);
    expect(back.maxBytes, 100);
    s.dispose();
  });

  testWidgets('learn from data fills the editor', (tester) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('meter/1', '{"kwh": 1.5, "ok": true}'));
    await tester.pumpWidget(MaterialApp(home: CheckEditorScreen(session: s)));
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Topic filter'),
      'meter/+',
    );
    await tester.tap(find.text('Learn from data'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'kwh'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'ok'), findsOneWidget);
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(s.checks.single.fields.map((f) => f.path).toSet(), {'kwh', 'ok'});
    s.dispose();
  });
}
