import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/quiet_topics.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/ui/screens/quiet_topics_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

var _id = 0;
MqttMessageRecord rec(
  String topic,
  DateTime at, {
  bool retain = false,
  bool restored = false,
}) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode('1')),
  qos: 0,
  retain: retain,
  timestamp: at,
  restored: restored,
);

void main() {
  final now = DateTime.now();
  DateTime ago(int seconds) => now.subtract(Duration(seconds: seconds));

  void fill(void Function(MqttMessageRecord) add) {
    // Reports every 10 s, last one 5 min ago: overdue.
    for (final s in [330, 320, 310, 300]) {
      add(rec('dead/sensor', ago(s)));
    }
    // Reports every 10 s, last one 4 s ago: fine.
    for (final s in [34, 24, 14, 4]) {
      add(rec('live/sensor', ago(s)));
    }
    // Retained configuration sent once, long ago.
    add(rec('dev/config', ago(7200), retain: true));
    // Only known from the last session.
    add(rec('old/value', ago(600), restored: true));
  }

  test('finds overdue topics and their usual interval', () {
    final tree = TopicTree();
    fill((m) => tree.add(m));
    final list = QuietTopics.find(tree, now: now);
    expect(list.map((q) => q.node.path), [
      'dev/config',
      'old/value',
      'dead/sensor',
      'live/sensor',
    ]);
    final dead = list.firstWhere((q) => q.node.path == 'dead/sensor');
    expect(dead.usualInterval, const Duration(seconds: 10));
    expect(dead.isOverdue, isTrue);
    final live = list.firstWhere((q) => q.node.path == 'live/sensor');
    expect(live.isOverdue, isFalse);
    final config = list.firstWhere((q) => q.node.path == 'dev/config');
    expect(config.isStatic, isTrue);
    expect(config.isOverdue, isFalse);
    expect(
      list.firstWhere((q) => q.node.path == 'old/value').notSeenThisSession,
      isTrue,
    );
  });

  test('never overdue sooner than the minimum', () {
    final tree = TopicTree();
    for (final ms in [900, 800, 700, 600]) {
      tree.add(rec('fast', now.subtract(Duration(milliseconds: ms))));
    }
    // 100 ms rhythm, silent 600 ms: 6× but below the 30 s floor.
    expect(QuietTopics.find(tree, now: now).single.isOverdue, isFalse);
  });

  testWidgets('screen lists overdue topics with friendly names', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    final session = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    await session.connect();
    // Listening for as long as the sample data goes back.
    session.stats.connectedAt = DateTime(2000);
    fill(session.ingest);
    session.setTopicName('dead/sensor', 'Freezer probe');
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(home: QuietTopicsScreen(session: session)),
      ),
    );
    await tester.pump();
    expect(find.text('Freezer probe'), findsOneWidget);
    expect(find.textContaining('usually every 10 s'), findsOneWidget);
    expect(find.text('old/value'), findsOneWidget);
    expect(find.text('live/sensor'), findsNothing);
    expect(find.text('dev/config'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pump();
    expect(find.text('live/sensor'), findsOneWidget);
    await tester.tap(find.text('Static retained'));
    await tester.pump();
    expect(find.text('dev/config'), findsOneWidget);

    // Offline, nothing can be overdue.
    await tester.tap(find.text('Overdue'));
    await session.disconnect();
    await tester.pump();
    expect(find.text('Freezer probe'), findsNothing);
    expect(find.textContaining('Not connected'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });
}
