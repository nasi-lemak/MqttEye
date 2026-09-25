import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_table.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/table_screen.dart';

var _id = 0;
MqttMessageRecord rec(String topic, String payload) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(payload)),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  void fill(void Function(MqttMessageRecord) add) {
    add(rec('sensors/kitchen/temperature', '21.5'));
    add(rec('sensors/hall/temperature', '19'));
    add(rec('sensors/attic/temperature', '27.25'));
    add(rec('sensors/hall/humidity', '40'));
    add(rec('z2m/a', '{"temperature": 20, "battery": 90}'));
    add(rec('z2m/b', '{"temperature": 18, "battery": 15}'));
    add(rec('z2m/c', '{"battery": 50}'));
  }

  test('matches a wildcard and extracts columns', () {
    final t = TopicTree();
    fill((m) => t.add(m));
    final rows = TopicTable.build(t, 'sensors/+/temperature', const []);
    expect(rows.map((r) => r.key).toSet(), {'kitchen', 'hall', 'attic'});

    TopicTable.sort(rows, 0, true);
    expect(rows.map((r) => r.key), ['hall', 'kitchen', 'attic']);
    TopicTable.sort(rows, 0, false);
    expect(rows.first.key, 'attic');

    final z = TopicTable.build(t, 'z2m/+', ['temperature', 'battery']);
    TopicTable.sort(z, 0, true);
    expect(z.map((r) => r.key), ['b', 'a', 'c']); // missing values last
    expect(z.first.values, [18, 15]);
    TopicTable.sort(z, 1, true);
    expect(z.first.key, 'b');
  });

  test('wildcard keys and invalid filters', () {
    expect(TopicTable.wildcardKey('a/+/c/#', 'a/x/c/d/e'), 'x / d/e');
    expect(TopicTable.wildcardKey('a/b', 'a/b'), 'a/b');
    expect(TopicTable.build(TopicTree(), 'a/#/b', const []), isEmpty);
    expect(TopicTable.parseFields(' a, ,b.c '), ['a', 'b.c']);
  });

  test('suggests a filter for a branch', () {
    final t = TopicTree();
    fill((m) => t.add(m));
    t.add(rec('rooms/kitchen/temperature', '1'));
    t.add(rec('rooms/hall/temperature', '2'));
    expect(TopicTable.suggestFilter(t.find('z2m')!), 'z2m/+');
    expect(TopicTable.suggestFilter(t.find('rooms')!), 'rooms/+/temperature');
    expect(TopicTable.suggestFilter(t.find('sensors')!), 'sensors/#');
  });

  testWidgets('table screen shows rows and field suggestions', (tester) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    fill(s.ingest);
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(session: s, filter: 'z2m/+'),
      ),
    );
    await tester.pump();
    expect(find.text('3 matching topics'), findsOneWidget);
    await tester.tap(find.widgetWithText(ActionChip, 'battery'));
    await tester.pump();
    expect(find.text('90'), findsOneWidget);
    expect(find.text('—'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
