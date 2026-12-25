import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/reply_template.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

import 'fake_transport.dart';

class V5Transport extends FakeTransport {
  V5Transport(super.profile);

  void request(
    String topic,
    String payload,
    String responseTopic,
    List<int> corr,
  ) => emit(
    IncomingMessage(
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(payload)),
      qos: 0,
      retain: false,
      responseTopic: responseTopic,
      correlationData: Uint8List.fromList(corr),
    ),
  );
}

void main() {
  late V5Transport t;

  BrokerSession connected(FakeAsync async, List<ResponderRule> rules) {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h', responders: rules),
      transportFactory: (p) => t = V5Transport(p),
    );
    s.connect();
    async.flushMicrotasks();
    return s;
  }

  List<String> sent() => [
    for (final r in t.publishedRequests) '${r.topic}=${utf8.decode(r.payload)}',
  ];

  test('reply template fields', () {
    final m = MqttMessageRecord(
      id: 1,
      topic: 'devices/lamp/get',
      payload: Uint8List.fromList(utf8.encode('{"cmd": "on", "n": {"a": 1}}')),
      qos: 0,
      retain: false,
      timestamp: DateTime(2026),
    );
    expect(
      ReplyTemplate.render(
        '{{topic:1}} {{topic:-1}} {{field:cmd}} {{field:n}} {{value}} {{counter}}',
        m,
        value: 'x',
        counter: 4,
      ),
      'lamp get on {"a":1} x 4',
    );
    expect(
      ReplyTemplate.render('{{payload}}', m),
      '{"cmd": "on", "n": {"a": 1}}',
    );
    expect(ReplyTemplate.render('{{topic:9}}|{{field:none}}', m), '|');
  });

  test('replies to matching messages with templated topic and payload', () {
    fakeAsync((async) {
      final s = connected(async, [
        ResponderRule(
          when: AlertRule(
            topicFilter: 'devices/+/get',
            condition: AlertCondition.any,
          ),
          replyTopic: 'devices/{{topic:1}}/state',
          replyPayload: '{"id": "{{topic:1}}", "n": {{counter}}}',
        ),
      ]);
      t.deliver('devices/lamp/get', '');
      t.deliver('other/topic', 'x');
      async.elapse(const Duration(milliseconds: 10));
      expect(sent(), ['devices/lamp/state={"id": "lamp", "n": 1}']);
      expect(s.responderCounts.values.single, 1);
      s.dispose();
    });
  });

  test('conditions and delay', () {
    fakeAsync((async) {
      final s = connected(async, [
        ResponderRule(
          when: AlertRule(
            topicFilter: 'pump/cmd',
            field: 'cmd',
            condition: AlertCondition.equals,
            value: 'start',
          ),
          replyTopic: 'pump/ack',
          replyPayload: 'started',
          delayMs: 2000,
        ),
      ]);
      t.deliver('pump/cmd', '{"cmd": "stop"}');
      t.deliver('pump/cmd', '{"cmd": "start"}');
      async.elapse(const Duration(milliseconds: 1999));
      expect(sent(), isEmpty);
      async.elapse(const Duration(milliseconds: 1));
      expect(sent(), ['pump/ack=started']);
      s.dispose();
    });
  });

  test('ignores the echo of its own replies (no loop)', () {
    fakeAsync((async) {
      // Subscribed to '#', so the fake broker echoes every publish back.
      final s = connected(async, [
        ResponderRule(
          when: AlertRule(topicFilter: '#', condition: AlertCondition.any),
          replyTopic: 'echo/reply',
          replyPayload: 'pong',
        ),
      ]);
      t.deliver('ping', 'x');
      async.elapse(const Duration(seconds: 1));
      expect(sent(), ['echo/reply=pong']);
      s.dispose();
    });
  });

  test('pauses a rule that fires too often', () {
    fakeAsync((async) {
      final rule = ResponderRule(
        when: AlertRule(topicFilter: 'flood', condition: AlertCondition.any),
        replyTopic: 'out',
        replyPayload: '{{counter}}',
      );
      final s = connected(async, [rule]);
      for (var i = 0; i < 30; i++) {
        t.deliver('flood', '$i');
      }
      async.elapse(const Duration(milliseconds: 10));
      expect(sent().length, BrokerSession.responderBurstLimit);
      expect(s.responders.single.enabled, isFalse);
      s.dispose();
    });
  });

  test('answers MQTT 5 requests on their response topic', () {
    fakeAsync((async) {
      final s = connected(async, [
        ResponderRule(
          when: AlertRule(
            topicFilter: 'svc/time',
            condition: AlertCondition.any,
          ),
          replyPayload: 'now',
        ),
      ]);
      t.request('svc/time', '?', 'reply/123', [7, 8]);
      async.elapse(const Duration(milliseconds: 10));
      final r = t.publishedRequests.single;
      expect(r.topic, 'reply/123');
      expect(r.correlationData, [7, 8]);
      s.dispose();
    });
  });

  test('saved with the profile', () {
    final p = ConnectionProfile(
      host: 'h',
      responders: [
        ResponderRule(
          name: 'Ack',
          when: AlertRule(
            topicFilter: 'a/#',
            condition: AlertCondition.contains,
            value: 'x',
          ),
          replyTopic: 'b',
          replyPayload: 'ok',
          qos: 1,
          delayMs: 500,
        ),
      ],
    );
    final r = ConnectionProfile.fromJson(p.toJson()).responders.single;
    expect(
      (r.name, r.when.topicFilter, r.when.condition, r.when.value),
      ('Ack', 'a/#', AlertCondition.contains, 'x'),
    );
    expect(
      (r.replyTopic, r.replyPayload, r.qos, r.delayMs),
      ('b', 'ok', 1, 500),
    );
  });
}
