// Faults found by using the app, in the third independent review.
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';
import 'package:mqtteye/ui/widgets/publish_safety.dart';

import 'fake_transport.dart';
import 'support/sample_data.dart';
import 'workspace_test.dart' show pumpApp, settle, tab;

MqttMessageRecord msg(
  int id, {
  bool retain = false,
  bool restored = false,
  String topic = 't',
}) => MqttMessageRecord(
  id: id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode('$id')),
  qos: 0,
  retain: retain,
  timestamp: DateTime(2026, 1, 1, 0, 0, id),
  restored: restored,
);

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  testWidgets('corrected settings are tried at once, without the old error', (
    t,
  ) async {
    FakeTransport.nextFailure = 'not authorized';
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        password: 'wrong',
        autoReconnect: false,
      ),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    await t.pump();
    expect(s.error, contains('not authorized'));

    // Only the name: nothing to try again.
    s.profile = s.profile.copy()..name = 'Plant';
    await t.pump();
    expect(s.error, isNotNull);

    FakeTransport.nextFailure = null;
    s.profile = s.profile.copy()..password = 'right';
    await t.pump(const Duration(seconds: 1));
    expect(s.isConnected, isTrue);
    expect(s.error, isNull);
  });

  testWidgets('permissions for production end with the connection', (t) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: 'h',
        production: true,
        responders: [ResponderRule(replyTopic: 'pong', replyPayload: '1')],
      ),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    await t.pump();
    s
      ..respondersPaused = false
      ..unlockProduction(const Duration(minutes: 5));
    FakeTransport.created.last.drop();
    await t.pump(const Duration(seconds: 20));
    expect(s.isConnected, isTrue);
    expect(s.respondersPaused, isTrue);
    expect(s.needsConfirmation, isTrue);
    await s.disconnect();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a retained message asks even while single ones do not', (
    t,
  ) async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h', production: true),
      transportFactory: FakeTransport.factory,
    );
    addTearDown(s.dispose);
    await s.connect();
    await t.pump();
    s.unlockProduction(const Duration(minutes: 5));
    PublishRequest r(bool retain) => PublishRequest(
      topic: 'a',
      payload: Uint8List.fromList([49]),
      retain: retain,
    );
    s.publish(r(false));
    expect(() => s.publish(r(true)), throwsA(isA<PublishNeedsConfirmation>()));
    s.publish(r(true), confirmed: true);
    await s.disconnect();
    await t.pump(const Duration(seconds: 1));
  });

  test('remembered values are not counted as received or as stored', () {
    final tree = TopicTree()
      ..add(msg(1, retain: true, restored: true, topic: 'old'))
      ..add(msg(2, restored: true))
      ..add(msg(3));
    expect(tree.receivedMessages, 1);
    expect(tree.retainedCount, 0);
    tree.add(msg(4, retain: true, topic: 'old'));
    expect(tree.retainedCount, 1);
    tree.remove('t');
    expect(tree.receivedMessages, 1);
    tree.clear();
    expect(tree.receivedMessages, 0);
  });

  testWidgets('paused rows show when the value came, not "now"', (t) async {
    final (_, sessions, _) = await pumpApp(
      t,
      profiles: [ConnectionProfile(name: 'Home', host: 'h')],
    );
    await t.tap(find.text('Home'));
    await settle(t);
    final s = sessions.sessions.single;
    s.ingest(rec('lamp', 'on', DateTime.now()));
    await settle(t);
    await t.tap(find.byTooltip('Pause view'));
    await settle(t);
    expect(find.textContaining('Paused at '), findsOneWidget);
    expect(find.text('now'), findsNothing);
    expect(find.textContaining(RegExp(r'^\d\d:\d\d:\d\d$')), findsOneWidget);
  });

  testWidgets('what runs by itself appears without moving the page', (t) async {
    final (_, sessions, _) = await pumpApp(
      t,
      profiles: [ConnectionProfile(name: 'Home', host: 'h', production: true)],
    );
    await t.tap(find.text('Home'));
    await settle(t);
    await t.tap(tab('Publish'));
    await settle(t);
    final topic = find.byType(TextField).first;
    final before = t.getTopLeft(topic);
    sessions.sessions.single.unlockProduction(const Duration(minutes: 5));
    await t.pump(const Duration(milliseconds: 100));
    expect(find.byType(UnlockedBar), findsOneWidget);
    expect(find.text('Ask again'), findsOneWidget);
    expect(t.getTopLeft(topic), before);
    sessions.sessions.single.lockProduction();
    await settle(t);
  });

  testWidgets('a topic page names the broker and says it is production; a '
      'refusal is visible above the publish sheet', (t) async {
    final (_, sessions, _) = await pumpApp(
      t,
      profiles: [ConnectionProfile(name: 'Plant', host: 'h', production: true)],
    );
    await t.tap(find.text('Plant'));
    await settle(t);
    final s = sessions.sessions.single;
    s.ingest(rec('lamp', 'on', DateTime.now()));
    await settle(t);
    await t.tap(find.text('lamp'));
    await settle(t);
    expect(find.byType(TopicDetailScreen), findsOneWidget);
    expect(find.text('Production · Plant'), findsOneWidget);

    await s.disconnect();
    await settle(t);
    await t.tap(find.byTooltip('Publish to this topic'));
    await settle(t);
    final button = find.widgetWithText(FilledButton, 'Publish');
    await t.ensureVisible(button);
    await t.tap(button);
    await settle(t);
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.textContaining('Nothing was sent'), findsOneWidget);
  });

  testWidgets('a saved message says what it sends; loading one can be undone', (
    t,
  ) async {
    await pumpApp(
      t,
      profiles: [
        ConnectionProfile(
          name: 'Home',
          host: 'h',
          templates: [
            PublishTemplate(name: 'Valve', topic: 'valve/set', payload: 'OPEN'),
          ],
        ),
      ],
    );
    await t.tap(find.text('Home'));
    await settle(t);
    await t.tap(tab('Publish'));
    await settle(t);
    await t.enterText(find.byType(TextField).at(1), 'my draft');
    await t.pump();
    final saved = find.textContaining('OPEN');
    await t.scrollUntilVisible(
      saved,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.tap(find.text('Valve'));
    await settle(t);
    expect(find.text('my draft'), findsNothing);
    await t.tap(find.text('Undo'));
    await settle(t);
    expect(find.text('my draft'), findsOneWidget);
  });
}
