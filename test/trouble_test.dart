// "Which machine is wrong, and since when?" without knowing where to look.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/quiet_topics.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/core/trouble.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';

import 'fake_transport.dart';
import 'workspace_test.dart' show pumpApp, settle, tab;

int _id = 0;
MqttMessageRecord msg(String topic, String payload, [DateTime? at]) =>
    MqttMessageRecord(
      id: _id++,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(payload)),
      qos: 0,
      retain: false,
      timestamp: at ?? DateTime(2026),
    );

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  test('only what starts like JSON and is none counts as broken', () {
    bool broken(String s) =>
        PayloadCodec.decode(Uint8List.fromList(utf8.encode(s))).isBrokenJson;
    for (final s in ['{"a":1', '{"a":1,}', ' { "a" 1}', '[{"a":1}', '["a",']) {
      expect(broken(s), isTrue, reason: s);
    }
    for (final s in ['{"a":1}', '[1,2]', '[INFO] on', 'on', '{on}', '', '21']) {
      expect(broken(s), isFalse, reason: s);
    }
  });

  test('looking for broken JSON keeps nothing decoded', () {
    final m = msg('t', '{"a":1');
    expect(m.isBrokenJson, isTrue);
    expect(msg('t', '{"a":1}').isBrokenJson, isFalse);
    expect(msg('t', '[INFO] on').isBrokenJson, isFalse);
  });

  test('an exported time says which zone it is in', () {
    final t = msg(
      't',
      '1',
      DateTime(2026, 3, 4, 5, 6, 7),
    ).toJson()['timestamp'];
    expect(t, matches(RegExp(r'^2026-03-04T05:06:07\.000[+-]\d\d:\d\d$')));
    expect(
      DateTime.parse('$t').isAtSameMomentAs(DateTime(2026, 3, 4, 5, 6, 7)),
      isTrue,
    );
  });

  test('branches count the trouble below them', () {
    final tree = TopicTree();
    for (final t in ['p/a/x', 'p/a/y', 'p/b/x']) {
      tree.add(msg(t, '1'));
    }
    final t = Trouble(TroubleKind.brokenJson, DateTime(2026));
    expect(tree.setTrouble(tree.find('p/a/x')!, t), isTrue);
    expect(tree.setTrouble(tree.find('p/a/x')!, t), isFalse);
    tree.setTrouble(tree.find('p/b/x')!, t);
    expect(tree.find('p')!.subtreeTrouble, 2);
    expect(tree.find('p/a')!.subtreeTrouble, 1);
    tree.remove('p/a/x');
    expect(tree.find('p')!.subtreeTrouble, 1);
    expect(tree.troubled.single.path, 'p/b/x');
    tree.setTrouble(tree.find('p/b/x')!, null);
    expect(tree.root.subtreeTrouble, 0);
    tree.setTrouble(tree.find('p/b/x')!, t);
    tree.clear();
    expect(tree.root.subtreeTrouble, 0);
    expect(tree.troubled, isEmpty);
  });

  test('the search goes on where it stopped, also after a clear', () {
    final tree = TopicTree();
    for (var i = 0; i < 1000; i++) {
      tree.add(msg('t/$i', '1'));
    }
    final scan = TroubleScan();
    final seen = <String>{};
    Trouble? look(TopicNode n) {
      seen.add(n.path);
      return Trouble(TroubleKind.check, DateTime(2026));
    }

    scan.step(tree, look, budget: Duration.zero);
    expect(seen.length, lessThan(1000));
    tree.clear();
    scan.step(tree, look);
    expect(tree.root.subtreeTrouble, 0);
    for (var i = 0; i < 1000; i++) {
      tree.add(msg('t/$i', '1'));
    }
    seen.clear();
    for (var i = 0; i < 100; i++) {
      scan.step(tree, look, budget: Duration.zero);
    }
    expect(seen.length, 1000);
    expect(tree.root.subtreeTrouble, 1000);
  });

  test('a topic found silent stays so until it speaks', () {
    final tree = TopicTree();
    final t0 = DateTime(2026);
    for (var i = 0; i < 5; i++) {
      tree.add(msg('p', '1', t0.add(Duration(seconds: i))));
    }
    final n = tree.find('p')!;
    QuietTopic after(int seconds, int observed) => QuietTopic(
      n,
      Duration(seconds: seconds),
      const Duration(seconds: 1),
      observed: Duration(seconds: observed),
    );
    expect(after(10, 10).isOverdue, isFalse);
    expect(after(10, 10).isLate, isTrue);
    expect(after(20, 20).isOverdue, isTrue);
    // Just reconnected: nothing learned yet ...
    expect(after(300, 2).isOverdue, isFalse);
    // ... unless it was known before.
    tree.setTrouble(n, Trouble(TroubleKind.silent, n.last!.timestamp));
    expect(after(300, 2).isOverdue, isTrue);
    tree.add(msg('p', '1', t0.add(const Duration(seconds: 300))));
    expect(after(0, 0).isOverdue, isFalse);
  });

  test('silence is only a fault where there was a rhythm', () {
    TopicNode node(List<double> gaps) {
      final tree = TopicTree();
      var at = DateTime(2026);
      tree.add(msg('p', '1', at));
      for (final g in gaps) {
        at = at.add(Duration(milliseconds: (g * 1000).round()));
        tree.add(msg('p', '1', at));
      }
      return tree.find('p')!;
    }

    // Every second, with the jitter of a real network.
    final steady = QuietTopics.rhythm(
      node([1, 1.1, .9, 1, 1.3, .7, 1, 1, 1.1, 1]),
    )!;
    expect(steady.usual, const Duration(seconds: 1));
    expect(steady.limit, QuietTopics.minOverdue);
    // Every minute: three minutes of silence.
    expect(
      QuietTopics.rhythm(node(List.filled(10, 60)))!.limit,
      const Duration(minutes: 3),
    );
    // A button, a door, a burst of three, two bursts far apart.
    for (final g in [
      [.4, .5, .4],
      [1.0, 40, 3, 700, 2, 90, 5, 600, 2, 30],
      [1.0, 1],
      [.1, .1, .1, 900, .1, .1, .1, 900, .1, .1, .1, 900],
    ]) {
      expect(
        QuietTopics.rhythm(node([for (final x in g) x.toDouble()])),
        isNull,
        reason: '$g',
      );
    }
  });

  testWidgets('shows broken messages without being asked', (tester) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [ConnectionProfile(name: 'Plant', host: 'plant')],
    );
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final t = FakeTransport.created.last;
    t.deliver('plant/oven/state', '{"t":1}');
    t.deliver('plant/pump/state', '{"t":1');
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(find.text('1 topic needs attention'), findsOneWidget);
    await tester.tap(find.text('Show'));
    await settle(tester);
    expect(find.byType(TopicDetailScreen), findsOneWidget);
    expect(find.text('plant/pump/state'), findsOneWidget);
    expect(find.textContaining('Broken JSON since'), findsOneWidget);
    // One good message in between is not the end of it; ten are.
    t.deliver('plant/pump/state', '{"t":1}');
    await tester.pageBack();
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(find.textContaining('needs attention'), findsOneWidget);
    for (var i = 0; i < 10; i++) {
      t.deliver('plant/pump/state', '{"t":1}');
    }
    await settle(tester);
    await tester.pump(const Duration(seconds: 2));
    await settle(tester);
    expect(find.textContaining('needs attention'), findsNothing);
    expect(sessions.sessions.single.tree.troubled, isEmpty);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('history shows when one field changed', (tester) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [ConnectionProfile(name: 'Plant', host: 'plant')],
    );
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final t = FakeTransport.created.last;
    for (var i = 0; i < 40; i++) {
      t.deliver('v', '{"t":$i,"pos":"${i < 25 ? 'open' : 'closed'}"}');
    }
    await settle(tester);
    await tester.tap(find.text('v'));
    await settle(tester);
    await tester.tap(find.text('History'));
    await settle(tester);
    await tester.tap(find.text('All messages'));
    await settle(tester);
    await tester.tap(find.text('Changes of pos'));
    await settle(tester);
    expect(find.text('2 of 40'), findsOneWidget);
    expect(find.textContaining('pos was open, now closed'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('the stream finds a topic and a value together', (tester) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [ConnectionProfile(name: 'Plant', host: 'plant')],
    );
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final t = FakeTransport.created.last;
    t.deliver('hall/valve', 'open');
    t.deliver('hall/valve', 'closed');
    t.deliver('hall/door', 'open');
    await tester.tap(tab('Stream'));
    await settle(tester);
    await tester.enterText(find.byType(TextField).hitTestable(), 'valve open');
    await settle(tester);
    expect(find.text('1 of 3 messages'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });
}
