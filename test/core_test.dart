import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/session_stats.dart';
import 'package:mqtteye/core/text_diff.dart';
import 'package:mqtteye/core/topic_matcher.dart';
import 'package:mqtteye/core/topic_tree.dart';
import 'package:mqtteye/models/mqtt_message.dart';

int _seq = 0;
MqttMessageRecord msg(
  String topic,
  String payload, {
  bool retain = false,
  DateTime? at,
}) => MqttMessageRecord(
  id: ++_seq,
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(payload)),
  qos: 0,
  retain: retain,
  timestamp: at ?? DateTime.now(),
);

void main() {
  group('TopicMatcher', () {
    test('exact and wildcard matching', () {
      expect(TopicMatcher.matches('a/b/c', 'a/b/c'), isTrue);
      expect(TopicMatcher.matches('a/+/c', 'a/b/c'), isTrue);
      expect(TopicMatcher.matches('a/+/c', 'a/b/d'), isFalse);
      expect(TopicMatcher.matches('a/#', 'a/b/c'), isTrue);
      expect(TopicMatcher.matches('a/#', 'a'), isTrue);
      expect(TopicMatcher.matches('#', 'x/y'), isTrue);
      expect(TopicMatcher.matches('+', 'x/y'), isFalse);
      expect(TopicMatcher.matches('+/+', '/x'), isTrue);
      expect(TopicMatcher.matches('a/b', 'a/b/c'), isFalse);
    });

    test(r'$ topics are not matched by leading wildcards', () {
      expect(TopicMatcher.matches('#', r'$SYS/broker/uptime'), isFalse);
      expect(
        TopicMatcher.matches('+/broker/#', r'$SYS/broker/uptime'),
        isFalse,
      );
      expect(TopicMatcher.matches(r'$SYS/#', r'$SYS/broker/uptime'), isTrue);
    });

    test('validation', () {
      expect(TopicMatcher.validateFilter('a/#'), isNull);
      expect(TopicMatcher.validateFilter('a/#/b'), isNotNull);
      expect(TopicMatcher.validateFilter('a/b#'), isNotNull);
      expect(TopicMatcher.validateFilter('a/+b'), isNotNull);
      expect(TopicMatcher.validateFilter(''), isNotNull);
      expect(TopicMatcher.validateTopic('a/+'), isNotNull);
      expect(TopicMatcher.validateTopic('a/b'), isNull);
    });
  });

  group('TopicTree', () {
    test('builds hierarchy and counts', () {
      final tree = TopicTree();
      tree.add(msg('home/kitchen/temp', '21'));
      tree.add(msg('home/kitchen/temp', '22'));
      tree.add(msg('home/living/temp', '19'));
      tree.add(msg('home', 'root value'));

      expect(tree.topicCount, 3); // two leaves + home itself
      expect(tree.totalMessages, 4);
      final home = tree.find('home')!;
      expect(home.children.keys, ['kitchen', 'living']);
      expect(home.subtreeMessageCount, 4);
      expect(home.hasValue, isTrue);
      final kt = tree.find('home/kitchen/temp')!;
      expect(kt.messageCount, 2);
      expect(kt.last!.decoded.text, '22');
      expect(kt.previous!.decoded.text, '21');
      expect(kt.depth, 2);
    });

    test('empty retained message deletes the topic and prunes parents', () {
      final tree = TopicTree();
      tree.add(msg('a/b/c', '1', retain: true));
      tree.add(msg('a/x', '2', retain: true));
      expect(tree.topicCount, 2);
      tree.add(msg('a/b/c', '', retain: true));
      expect(tree.find('a/b/c'), isNull);
      expect(tree.find('a/b'), isNull);
      expect(tree.find('a'), isNotNull);
      expect(tree.topicCount, 1);
      expect(tree.totalMessages, 1);
    });

    test('history is bounded', () {
      final tree = TopicTree(maxHistoryPerTopic: 3);
      for (var i = 0; i < 10; i++) {
        tree.add(msg('t', '$i'));
      }
      final n = tree.find('t')!;
      expect(n.history.length, 3);
      expect(n.messageCount, 10);
      tree.applyHistoryLimit(1);
      expect(n.history.single.decoded.text, '9');
    });

    test('natural sort order', () {
      final tree = TopicTree();
      for (final t in ['s10', 's2', 's1', 'B', 'a']) {
        tree.add(msg('x/$t', '1'));
      }
      expect(tree.find('x')!.children.keys, ['a', 'B', 's1', 's2', 's10']);
    });

    test('visible nodes honours expansion and search', () {
      final tree = TopicTree();
      tree.add(msg('a/b/c', '1'));
      tree.add(msg('d/e', '1'));
      expect(tree.visibleNodes().map((n) => n.path), ['a', 'd']);
      tree.setExpanded(tree.find('a')!, true);
      expect(tree.visibleNodes().map((n) => n.path), ['a', 'a/b', 'd']);
      expect(tree.visibleNodes(query: 'E').map((n) => n.path), ['d', 'd/e']);
      tree.setExpandedAll(true);
      expect(tree.visibleNodes().length, 5);
    });

    test('a first look is not a closed line, but not against the user', () {
      final tree = TopicTree();
      tree.add(msg('plant/a/v', '1'));
      tree.add(msg('plant/b/v', '1'));
      final seen = tree.find('plant')!.firstSeen!;
      final later = seen.add(const Duration(seconds: 2));
      expect(tree.openFirstLook(tree.visibleRows(), seen), isFalse);
      expect(tree.openFirstLook(tree.visibleRows(), later), isTrue);
      expect(tree.visibleRows().length, 3);
      tree.setRowExpanded(tree.visibleRows().first, false);
      expect(tree.openFirstLook(tree.visibleRows(), later), isFalse);
      expect(tree.visibleRows().length, 1);

      // A large tree opens only when it has a single top level.
      final large = TopicTree();
      for (var i = 0; i < 40; i++) {
        large.add(msg('plant/line${i % 4}/s$i', '1'));
      }
      final then = large
          .find('plant')!
          .firstSeen!
          .add(const Duration(seconds: 2));
      expect(large.openFirstLook(large.visibleRows(), then), isTrue);
      expect(large.visibleRows().length, 5);
      expect(large.openFirstLook(large.visibleRows(), then), isFalse);
    });

    test('leading slash creates an empty level', () {
      final tree = TopicTree();
      tree.add(msg('/foo', '1'));
      expect(tree.find('')!.children.keys, ['foo']);
      expect(tree.find('/foo')!.path, '/foo');
    });
  });

  group('PayloadCodec', () {
    Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));

    test('detects kinds', () {
      expect(PayloadCodec.decode(Uint8List(0)).kind, PayloadKind.empty);
      expect(PayloadCodec.decode(b('{"a":1}')).kind, PayloadKind.json);
      expect(PayloadCodec.decode(b('42')).kind, PayloadKind.json);
      expect(PayloadCodec.decode(b('hello')).kind, PayloadKind.text);
      expect(
        PayloadCodec.decode(Uint8List.fromList([0, 1, 2, 255])).kind,
        PayloadKind.binary,
      );
    });

    test('numeric fields', () {
      expect(PayloadCodec.numericFields(PayloadCodec.decode(b('21.5'))), {
        '': 21.5,
      });
      expect(PayloadCodec.numericFields(PayloadCodec.decode(b('ON'))), {'': 1});
      expect(
        PayloadCodec.numericFields(
          PayloadCodec.decode(
            b('{"t":20,"s":{"h":"55"},"ok":true,"n":"x","l":[1,2]}'),
          ),
        ),
        {'t': 20, 's.h': 55, 'ok': 1, 'l[0]': 1, 'l[1]': 2},
      );
    });

    test('encode', () {
      expect(PayloadCodec.encode('0a ff 10', PayloadEncoding.hex), [
        0x0a,
        0xff,
        0x10,
      ]);
      expect(PayloadCodec.encode('0x0AFF', PayloadEncoding.hex), [0x0a, 0xff]);
      expect(
        () => PayloadCodec.encode('abc', PayloadEncoding.hex),
        throwsFormatException,
      );
      expect(
        () => PayloadCodec.encode('{', PayloadEncoding.json),
        throwsFormatException,
      );
      expect(PayloadCodec.encode('AQI=', PayloadEncoding.base64), [1, 2]);
    });

    test('render', () {
      expect(
        PayloadCodec.render(b('{"a":1}'), PayloadFormat.auto),
        '{\n  "a": 1\n}',
      );
      expect(
        PayloadCodec.render(b('AB'), PayloadFormat.hex),
        startsWith('00000000  41 42'),
      );
      expect(PayloadCodec.render(b('AB'), PayloadFormat.base64), 'QUI=');
    });

    test('preview collapses whitespace', () {
      final d = PayloadCodec.decode(b('{\n  "a": 1\n}'));
      expect(PayloadCodec.preview(d, b('')), '{ "a": 1 }');
    });
  });

  group('TextDiff', () {
    test('detects changed lines', () {
      final d = TextDiff.lines('a\nb\nc', 'a\nB\nc\nd');
      expect(d.map((l) => '$l').toList(), [' a', '-b', '+B', ' c', '+d']);
    });

    test('identical', () {
      expect(
        TextDiff.lines('x', 'x').every((l) => l.op == DiffOp.same),
        isTrue,
      );
    });
  });

  group('SessionStats', () {
    test('rate history', () {
      final s = SessionStats(windowSeconds: 10);
      final t0 = DateTime.fromMillisecondsSinceEpoch(1000000);
      s.recordIncoming(10, t0);
      s.recordIncoming(10, t0);
      s.recordIncoming(5, t0.add(const Duration(seconds: 2)));
      final h = s.incomingHistory(3, t0.add(const Duration(seconds: 2)));
      expect(h, [2, 0, 1]);
      expect(s.bytesIn, 25);
      // Buckets older than the window are cleared.
      final later = t0.add(const Duration(seconds: 30));
      expect(s.incomingHistory(10, later).every((v) => v == 0), isTrue);
    });
  });
}
