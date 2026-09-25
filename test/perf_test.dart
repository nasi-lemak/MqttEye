import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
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
}
