import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';

var _id = 0;
MqttMessageRecord rec(String topic, {DateTime? at}) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode('1')),
  qos: 0,
  retain: false,
  timestamp: at ?? DateTime.now(),
);

void main() {
  group('friendly names', () {
    BrokerSession session() => BrokerSession(
      profile: ConnectionProfile(host: 'h', subscriptions: []),
    );

    test('display name uses the nearest named ancestor', () {
      final s = session();
      s.setTopicName('z2m/0x00158d', 'Kitchen sensor');
      expect(s.nameOf('z2m/0x00158d'), 'Kitchen sensor');
      expect(s.displayName('z2m/0x00158d'), 'Kitchen sensor');
      expect(
        s.displayName('z2m/0x00158d/temperature'),
        'Kitchen sensor/temperature',
      );
      expect(s.displayName('z2m/0x00158dX'), isNull);
      expect(s.label('other/topic'), 'other/topic');
      s.setTopicName('z2m/0x00158d/temperature', 'Kitchen temp');
      expect(s.displayName('z2m/0x00158d/temperature'), 'Kitchen temp');
      s.setTopicName('z2m/0x00158d', '  ');
      expect(s.nameOf('z2m/0x00158d'), isNull);
      s.dispose();
    });

    test('names are saved with the profile', () {
      final p = ConnectionProfile(host: 'h', topicNames: {'a/b': 'Lamp'});
      final back = ConnectionProfile.fromJson(p.toJson());
      expect(back.topicNames, {'a/b': 'Lamp'});
    });

    test('tree filter matches friendly names and shows the branch', () {
      final s = session();
      s.ingest(rec('z2m/0x00158d/temperature'));
      s.ingest(rec('z2m/0x00158d/humidity'));
      s.ingest(rec('z2m/other/temperature'));
      s.setTopicName('z2m/0x00158d', 'Kitchen sensor');
      final paths = s.tree
          .visibleNodes(query: 'kitchen', names: s.topicNames)
          .map((n) => n.path);
      expect(paths, [
        'z2m',
        'z2m/0x00158d',
        'z2m/0x00158d/humidity',
        'z2m/0x00158d/temperature',
      ]);
      s.dispose();
    });
  });

  group('tree sorting', () {
    final t0 = DateTime(2026, 1, 1);
    TopicTree tree() {
      final t = TopicTree();
      t.add(rec('b/x', at: t0));
      t.add(rec('b/x', at: t0.add(const Duration(seconds: 1))));
      t.add(rec('b/x', at: t0.add(const Duration(seconds: 2))));
      t.add(rec('a/y', at: t0.add(const Duration(seconds: 3))));
      t.add(rec('c/z', at: t0.add(const Duration(seconds: 10))));
      return t;
    }

    List<String> top(TopicTree t, TopicSort s) => t
        .visibleNodes(sort: s)
        .where((n) => n.depth == 0)
        .map((n) => n.name)
        .toList();

    test('by name, recency and message count', () {
      final t = tree();
      expect(top(t, TopicSort.name), ['a', 'b', 'c']);
      expect(top(t, TopicSort.recent), ['c', 'a', 'b']);
      expect(top(t, TopicSort.busiest), ['b', 'a', 'c']);
    });

    test('sorted views refresh when messages arrive', () {
      final t = tree();
      expect(top(t, TopicSort.recent).first, 'c');
      t.add(rec('a/y', at: t0.add(const Duration(seconds: 20))));
      expect(top(t, TopicSort.recent).first, 'a');
    });
  });
}
