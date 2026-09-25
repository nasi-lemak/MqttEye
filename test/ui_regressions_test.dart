import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/publish_sequence.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/sequences_screen.dart';
import 'package:mqtteye/ui/screens/table_screen.dart';

MqttMessageRecord rec(String topic, String p) => MqttMessageRecord(
  id: DateTime.now().microsecondsSinceEpoch,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(p)),
  qos: 0,
  retain: false,
  timestamp: DateTime.now(),
);

void main() {
  testWidgets('table: clearing fields after sorting a later column', (
    tester,
  ) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('d/a', '{"x": 1, "y": 2, "z": 3}'));
    s.ingest(rec('d/b', '{"x": 4, "y": 5, "z": 6}'));
    await tester.pumpWidget(
      MaterialApp(
        home: TableScreen(session: s, filter: 'd/+'),
      ),
    );
    await tester.enterText(
      find.widgetWithText(TextField, 'JSON fields (columns)'),
      'x, y, z',
    );
    await tester.pump();
    await tester.tap(find.text('z'));
    await tester.pump();
    await tester.enterText(
      find.widgetWithText(TextField, 'JSON fields (columns)'),
      '',
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('Value'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });

  testWidgets('sequence editor keeps edits of steps scrolled out of view', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    final seq = PublishSequence(
      name: 'Long',
      steps: [
        for (var i = 0; i < 8; i++) SequenceStep(topic: 't/$i', payload: 'p$i'),
      ],
    );
    s.saveSequence(seq);
    await tester.pumpWidget(
      MaterialApp(
        home: SequenceEditorScreen(session: s, initial: seq),
      ),
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'p0'), 'changed');
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(Scrollable).first, const Offset(0, 3000));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(s.sequences.single.steps.first.payload, 'changed');
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
