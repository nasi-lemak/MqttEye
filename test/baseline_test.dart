import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/baseline_store.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/baselines_screen.dart';

var _id = 0;
MqttMessageRecord rec(String topic, String p, {bool retain = true}) =>
    MqttMessageRecord(
      id: ++_id,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(p)),
      qos: 0,
      retain: retain,
      timestamp: DateTime.now(),
    );

Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));

void main() {
  test('capture respects filter and retained-only', () {
    final latest = [
      rec('dev/a', '1'),
      rec('dev/b', '2', retain: false),
      rec('other', '3'),
    ];
    expect(BrokerSnapshot.capture('x', latest, filter: 'dev/#').values.keys, [
      'dev/a',
      'dev/b',
    ]);
    expect(
      BrokerSnapshot.capture('x', latest, retainedOnly: true).values.keys,
      ['dev/a', 'other'],
    );
  });

  test('diff finds changed, added, removed', () {
    final d = BaselineDiff.compare(
      {'a': b('1'), 'b': b('2'), 'c': b('3')},
      {'a': b('1'), 'b': b('20'), 'd': b('4')},
    );
    expect(d.changed, ['b']);
    expect(d.added, ['d']);
    expect(d.removed, ['c']);
    expect(d.unchanged, 1);
    expect(d.isEmpty, isFalse);
  });

  test('store round trip, newest first, delete', () async {
    final dir = await Directory.systemTemp.createTemp('mqtteye-base');
    addTearDown(() => dir.delete(recursive: true));
    final store = BaselineStore(dir);
    final first = await store.save(
      'p',
      BrokerSnapshot(
        name: 'before',
        created: DateTime(2026, 1, 1),
        filter: '#',
        values: {'a': b('1')},
      ),
    );
    await store.save(
      'p',
      BrokerSnapshot(
        name: 'after',
        created: DateTime(2026, 1, 2),
        filter: 'x/#',
        values: {'x/y': b('\u0000ÿ')},
      ),
    );
    final list = await store.list('p');
    expect(list.map((e) => e.name), ['after', 'before']);
    expect(list.first.values['x/y'], b('\u0000ÿ'));
    expect(list.first.filter, 'x/#');
    await store.delete(first);
    expect((await store.list('p')).single.name, 'after');
    expect(await store.list('none'), isEmpty);
  });

  testWidgets('diff screen lists the differences', (tester) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('a', '1'));
    s.ingest(rec('b', '{"v": 2}'));
    s.ingest(rec('new', 'x'));
    final snap = BrokerSnapshot(
      name: 'Before update',
      created: DateTime(2026),
      filter: '#',
      values: {'a': b('1'), 'b': b('{"v": 1}'), 'gone': b('bye')},
    );
    await tester.pumpWidget(
      MaterialApp(
        home: BaselineDiffScreen(session: s, baseline: snap),
      ),
    );
    await tester.pump();
    expect(find.text('1 changed'), findsOneWidget);
    expect(find.text('1 new'), findsOneWidget);
    expect(find.text('1 gone'), findsOneWidget);
    expect(find.text('1 unchanged'), findsOneWidget);
    await tester.tap(find.text('b'));
    await tester.pumpAndSettle();
    expect(find.textContaining('"v": 1'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
