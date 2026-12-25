import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';

import 'fake_transport.dart';

/// Guards against performance regressions on busy brokers. Limits are
/// generous so the test is stable on slow CI machines.
void main() {
  test('ingests 200k messages over 10k topics quickly and bounded', () {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      historyPerTopic: 50,
      streamLimit: 5000,
      transportFactory: FakeTransport.factory,
    );
    final payload = Uint8List.fromList(
      utf8.encode('{"temperature": 21.5, "humidity": 40, "ok": true}'),
    );
    final now = DateTime.now();
    final sw = Stopwatch()..start();
    for (var i = 0; i < 200000; i++) {
      s.ingest(
        MqttMessageRecord(
          id: i,
          topic:
              'site/${i % 10}/line/${(i ~/ 10) % 20}/dev/${i % 10000 ~/ 200}/v${i % 5}',
          payload: payload,
          qos: 0,
          retain: false,
          timestamp: now,
        ),
      );
    }
    final ingestMs = sw.elapsedMilliseconds;
    expect(s.tree.totalMessages, 200000);
    expect(s.streamLength, 5000);
    for (final n in s.tree.allTopics) {
      expect(n.history.length, lessThanOrEqualTo(50));
    }

    sw.reset();
    s.tree.setExpandedAll(true);
    final visible = s.tree.visibleNodes();
    final filtered = s.tree.visibleNodes(query: 'dev/7');
    final treeMs = sw.elapsedMilliseconds;

    // ignore: avoid_print
    print(
      'ingest 200k: ${ingestMs}ms, topics: ${s.tree.topicCount}, '
      'visible rows: ${visible.length} (+${filtered.length} filtered) in ${treeMs}ms',
    );
    expect(ingestMs, lessThan(10000));
    expect(treeMs, lessThan(2000));
    s.dispose();
  });

  MqttMessageRecord msg(int i, String topic, Uint8List payload) =>
      MqttMessageRecord(
        id: i,
        topic: topic,
        payload: payload,
        qos: 0,
        retain: false,
        timestamp: DateTime.now(),
      );

  test('50,000 topics: building, searching and expanding stay quick', () {
    final tree = TopicTree(maxHistoryPerTopic: 200);
    final payload = Uint8List(40);
    final sw = Stopwatch()..start();
    for (var i = 0; i < 50000; i++) {
      tree.add(
        msg(i, 'site/${i % 10}/hall/${i ~/ 10 % 50}/dev/$i/value', payload),
      );
    }
    final insert = sw.elapsedMilliseconds;
    sw.reset();
    tree.setExpandedAll(true);
    final all = tree.visibleRows().length;
    final expand = sw.elapsedMilliseconds;
    sw.reset();
    final hits = tree.visibleRows(query: 'dev/4999').length;
    final search = sw.elapsedMilliseconds;
    // ignore: avoid_print
    print(
      '50k topics: insert ${insert}ms, expand all ${expand}ms ($all rows), '
      'search ${search}ms ($hits rows)',
    );
    expect(tree.topicCount, 50000);
    expect(all, greaterThan(50000));
    expect(insert, lessThan(5000));
    expect(expand, lessThan(2000));
    expect(search, lessThan(2000));
  });

  test('very deep topics neither recurse too far nor get lost', () {
    final tree = TopicTree();
    // MQTT allows 65,535 bytes: that is up to 32,768 levels.
    final deep = List.filled(2000, 'x').join('/');
    tree.add(msg(1, deep, Uint8List(1)));
    tree.add(msg(2, '$deep/y', Uint8List(1)));
    expect(tree.topicCount, 2);
    tree.setExpandedAll(true);
    expect(tree.visibleRows().last.node.path, '$deep/y');
    tree.remove('$deep/y');
    expect(tree.topicCount, 1);
  });

  group('memory', () {
    test('histories stay below the limit, biggest topics first', () {
      final tree = TopicTree(
        maxHistoryPerTopic: 200,
        maxHistoryCost: 10 * 1024 * 1024,
      );
      final image = Uint8List(200 * 1024);
      final small = Uint8List(20);
      for (var i = 0; i < 1000; i++) {
        tree.add(msg(i * 2, 'cam/${i % 5}', image));
        tree.add(msg(i * 2 + 1, 'sensor/${i % 10}', small));
        expect(tree.historyCost, lessThanOrEqualTo(10 * 1024 * 1024));
      }
      expect(tree.memoryTrims, greaterThan(0));
      for (var i = 0; i < 10; i++) {
        expect(tree.find('sensor/$i')!.history.length, 100);
      }
      for (var i = 0; i < 5; i++) {
        expect(tree.find('cam/$i')!.hasValue, isTrue);
      }
      // The books are right.
      final sum = [
        for (final n in tree.allTopics)
          for (final m in n.history) TopicTree.messageCost(m),
      ].fold(0, (a, b) => a + b);
      expect(tree.historyCost, sum);
    });

    test('latest values above the limit do not cause endless trimming', () {
      final tree = TopicTree(maxHistoryCost: 1024 * 1024);
      final big = Uint8List(100 * 1024);
      final sw = Stopwatch()..start();
      for (var i = 0; i < 20000; i++) {
        tree.add(msg(i, 'big/${i % 50}', big));
      }
      expect(tree.topicCount, 50);
      expect(tree.allTopics.every((n) => n.hasValue), isTrue);
      expect(sw.elapsedMilliseconds, lessThan(3000));
    });

    test('a client inventing topics cannot fill the memory', () {
      final tree = TopicTree(maxTopics: 1000);
      for (var i = 0; i < 5000; i++) {
        tree.add(msg(i, 'req/$i', Uint8List(4)));
      }
      expect(tree.topicCount, lessThanOrEqualTo(1000));
      expect(tree.messagesOnIgnoredTopics, greaterThan(3900));
      // Known topics go on.
      tree.add(msg(9999, 'req/5', Uint8List.fromList([1])));
      expect(tree.find('req/5')!.last!.id, 9999);
    });

    test('the stream counts bytes as well as messages', () {
      final s = BrokerSession(
        profile: ConnectionProfile(host: 'h'),
        transportFactory: FakeTransport.factory,
      );
      final big = Uint8List(1024 * 1024);
      for (var i = 0; i < 200; i++) {
        s.ingest(msg(i, 'cam', big));
      }
      final bytes = s.stream.fold(0, (a, m) => a + m.size);
      expect(bytes, lessThanOrEqualTo(BrokerSession.maxStreamCost));
      expect(s.streamDropped, greaterThan(0));
      s.clearStream();
      s.ingest(msg(999, 'cam', big));
      expect(s.streamLength, 1);
      s.dispose();
    });
  });
}
