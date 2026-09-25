import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/placeholders.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/publish_sequence.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/sequences_screen.dart';

import 'fake_transport.dart';

PublishSequence seq({int repeat = 1}) => PublishSequence(
  name: 'Test',
  repeat: repeat,
  steps: [
    SequenceStep(topic: 'dev/mode', payload: 'manual', waitMs: 2000),
    SequenceStep(topic: 'dev/trigger', payload: 'go {{counter}}', waitMs: 5000),
    SequenceStep(topic: 'dev/mode', payload: 'auto', waitMs: 0),
  ],
);

void main() {
  setUp(FakeTransport.created.clear);

  BrokerSession connected(FakeAsync async, {bool reconnect = true}) {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        subscriptions: [],
        autoReconnect: reconnect,
      ),
      transportFactory: FakeTransport.factory,
    );
    s.connect();
    async.flushMicrotasks();
    return s;
  }

  List<String> sent() => [
    for (final r in FakeTransport.created.single.publishedRequests)
      '${r.topic}=${utf8.decode(r.payload)}',
  ];

  test('plays steps with their pauses', () {
    fakeAsync((async) {
      final s = connected(async);
      s.runSequence(seq());
      expect(sent(), ['dev/mode=manual']);
      expect(s.sequenceStep, 0);
      async.elapse(const Duration(milliseconds: 1999));
      expect(sent().length, 1);
      async.elapse(const Duration(milliseconds: 1));
      expect(sent().last, 'dev/trigger=go 1');
      async.elapse(const Duration(seconds: 5));
      expect(sent().last, 'dev/mode=auto');
      async.elapse(const Duration(seconds: 1));
      expect(s.runningSequence, isNull, reason: 'finished');
      expect(sent().length, 3);
      s.dispose();
    });
  });

  test('repeats, and runs until stopped', () {
    fakeAsync((async) {
      final s = connected(async);
      s.runSequence(seq(repeat: 2));
      async.elapse(const Duration(minutes: 1));
      expect(sent().length, 6);
      expect(s.runningSequence, isNull);

      s.runSequence(seq(repeat: 0));
      async.elapse(const Duration(seconds: 70)); // 10 rounds of 7 s
      expect(s.runningSequence, isNotNull);
      final n = sent().length;
      s.stopSequence();
      async.elapse(const Duration(minutes: 1));
      expect(sent().length, n);
      expect(s.runningSequence, isNull);
      s.dispose();
    });
  });

  test('stops with an error when the connection is gone', () {
    fakeAsync((async) {
      final s = connected(async, reconnect: false);
      s.runSequence(seq());
      FakeTransport.created.single.drop();
      async.elapse(const Duration(seconds: 3));
      expect(s.runningSequence, isNull);
      expect(s.sequenceError, 'Not connected');
      s.dispose();
    });
  });

  test('saved with the profile; placeholders', () {
    final p = ConnectionProfile(host: 'h', sequences: [seq(repeat: 0)]);
    final back = ConnectionProfile.fromJson(p.toJson()).sequences.single;
    expect(back.repeat, 0);
    expect(back.steps[1].payload, 'go {{counter}}');
    expect(back.duration, const Duration(seconds: 7));
    expect(
      Placeholders.expand('n={{counter}} x={{nope}}', counter: 3),
      'n=3 x={{nope}}',
    );
    expect(
      Placeholders.expand(
        '{{unix}}',
        now: DateTime.fromMillisecondsSinceEpoch(5000),
      ),
      '5',
    );
  });

  testWidgets('editor creates a sequence', (tester) async {
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    await tester.pumpWidget(MaterialApp(home: SequencesScreen(session: s)));
    await tester.tap(find.text('New sequence'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Topic'), 'a/b');
    await tester.enterText(find.widgetWithText(TextFormField, 'Payload'), 'hi');
    await tester.tap(find.text('Add step'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    final saved = s.sequences.single;
    expect(saved.steps.length, 2);
    expect(saved.steps.first.topic, 'a/b');
    expect(saved.steps.first.payload, 'hi');
    expect(saved.steps.last.topic, 'a/b', reason: 'new step copies the topic');
    expect(find.textContaining('2 steps'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });
}
