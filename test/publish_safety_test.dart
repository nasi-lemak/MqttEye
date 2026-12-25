import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

import 'fake_transport.dart';

PublishRequest req(
  String topic, [
  String payload = 'x',
  int qos = 0,
  bool retain = false,
]) => PublishRequest(
  topic: topic,
  payload: Uint8List.fromList(utf8.encode(payload)),
  qos: qos,
  retain: retain,
);

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  (BrokerSession, FakeTransport) open(
    FakeAsync async, {
    bool readOnly = false,
    bool production = false,
  }) {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h')
        ..readOnly = readOnly
        ..production = production,
      transportFactory: FakeTransport.factory,
    );
    s.connect();
    async.elapse(const Duration(milliseconds: 200));
    expect(s.isConnected, isTrue);
    return (s, FakeTransport.created.last);
  }

  group('delivery', () {
    test('QoS 0 is only ever "sent"', () {
      fakeAsync((async) {
        final (s, _) = open(async);
        final m = s.publish(req('a'));
        async.elapse(const Duration(minutes: 1));
        expect(m.delivery!.state, DeliveryState.sent);
        expect(s.waitingForAck, 0);
        s.dispose();
      });
    });

    for (final qos in [1, 2]) {
      test('QoS $qos waits for the acknowledgement of its own packet', () {
        fakeAsync((async) {
          final (s, t) = open(async);
          t.autoAck = false;
          final a = s.publish(req('a', 'x', qos));
          final b = s.publish(req('b', 'x', qos));
          async.elapse(const Duration(seconds: 1));
          expect(a.delivery!.state, DeliveryState.waiting);
          expect(s.waitingForAck, 2);
          t.ack(2);
          async.flushMicrotasks();
          expect(a.delivery!.state, DeliveryState.waiting);
          expect(b.delivery!.state, DeliveryState.acknowledged);
          s.dispose();
        });
      });
    }

    test('a refusal carries its reason', () {
      fakeAsync((async) {
        final (s, t) = open(async);
        t.autoAck = false;
        final m = s.publish(req('a', 'x', 1));
        t.ack(1, accepted: false, reason: 'Not authorized');
        expect(m.delivery!.state, DeliveryState.rejected);
        expect(m.delivery!.reason, 'Not authorized');
        s.dispose();
      });
    });

    test('silence times out, and a late answer still counts', () {
      addTearDown(() => BrokerSession.newStopwatch = Stopwatch.new);
      fakeAsync((async) {
        BrokerSession.newStopwatch = async.getClock(DateTime(2026)).stopwatch;
        final (s, t) = open(async);
        t.autoAck = false;
        final m = s.publish(req('a', 'x', 1));
        async.elapse(BrokerSession.ackTimeout + const Duration(seconds: 2));
        expect(m.delivery!.state, DeliveryState.timedOut);
        t.ack(1);
        expect(m.delivery!.state, DeliveryState.acknowledged);
        s.dispose();
      });
    });

    test('losing the connection leaves the outcome unknown', () {
      fakeAsync((async) {
        final (s, t) = open(async);
        t.autoAck = false;
        final m = s.publish(req('a', 'x', 1));
        t.drop();
        async.flushMicrotasks();
        expect(m.delivery!.state, DeliveryState.unknown);
        expect(s.waitingForAck, 0);
        s.dispose();
      });
    });
  });

  group('every way to publish', () {
    final paths = <String, void Function(BrokerSession, {bool confirmed})>{
      'publish': (s, {confirmed = false}) =>
          s.publish(req('a'), confirmed: confirmed),
      'dashboard tile': (s, {confirmed = false}) => s.publishFromTile(
        DashboardTile(type: TileType.button, commandTopic: 'a'),
        '1',
        confirmed: confirmed,
      ),
      'retained delete': (s, {confirmed = false}) =>
          s.deleteRetained('a', confirmed: confirmed),
      'repeat': (s, {confirmed = false}) => s.startRepeat(
        (_) => req('a'),
        const Duration(seconds: 1),
        confirmed: confirmed,
      ),
    };
    paths.forEach((name, run) {
      test('$name: read-only refuses even when confirmed', () {
        fakeAsync((async) {
          final (s, t) = open(async, readOnly: true);
          expect(() => run(s, confirmed: true), throwsA(isA<PublishBlocked>()));
          async.elapse(const Duration(seconds: 5));
          expect(t.publishedRequests, isEmpty);
          s.dispose();
        });
      });

      test('$name: production needs a confirmation', () {
        fakeAsync((async) {
          final (s, t) = open(async, production: true);
          expect(() => run(s), throwsA(isA<PublishNeedsConfirmation>()));
          expect(t.publishedRequests, isEmpty);
          run(s, confirmed: true);
          expect(t.publishedRequests, hasLength(1));
          s.dispose();
        });
      });
    });

    test('the transport itself refuses on read-only connections', () {
      final t = FakeTransport(ConnectionProfile(host: 'h')..readOnly = true)
        ..readOnly = true;
      expect(() => t.publish(req('a')), throwsA(isA<PublishBlocked>()));
      expect(t.publishedRequests, isEmpty);
    });

    test('responders keep quiet on read-only and production', () {
      for (final production in [true, false]) {
        fakeAsync((async) {
          final (s, t) = open(
            async,
            production: production,
            readOnly: !production,
          );
          s.saveResponder(
            ResponderRule(
              name: 'r',
              when: AlertRule(
                topicFilter: 'ask',
                condition: AlertCondition.any,
                cooldownSeconds: 0,
              ),
              replyTopic: 'answer',
              replyPayload: 'ok',
            ),
          );
          t.deliver('ask', '?');
          async.elapse(const Duration(seconds: 2));
          expect(t.publishedRequests, isEmpty);
          s.dispose();
        });
      }
    });

    test('unlocking production lasts only as long as asked', () {
      fakeAsync((async) {
        final (s, _) = open(async, production: true);
        s.unlockProduction(const Duration(minutes: 5));
        expect(s.needsConfirmation, isFalse);
        s.lockProduction();
        expect(s.needsConfirmation, isTrue);
        s.dispose();
      });
    });

    test('a read-only connection registers no last will', () {
      final p = ConnectionProfile(host: 'h')
        ..will = LastWill(enabled: true, topic: 'gone')
        ..readOnly = true;
      expect(p.effectiveWill.enabled, isFalse);
      final back = ConnectionProfile.fromJson(p.toJson());
      expect(back.readOnly, isTrue);
      expect(back.will.enabled, isTrue);
    });
  });

  group('automation', () {
    test('repeats are listed, counted and stopped by one switch', () {
      fakeAsync((async) {
        final (s, t) = open(async);
        s.startRepeat((_) => req('a'), const Duration(seconds: 1));
        async.elapse(const Duration(milliseconds: 3100));
        expect(t.publishedRequests.length, 4);
        expect(s.automations.single.label, contains('a'));
        s.stopAutomation();
        expect(s.automations, isEmpty);
        async.elapse(const Duration(seconds: 5));
        expect(t.publishedRequests.length, 4);
        s.dispose();
      });
    });

    test('a repeat ends when the broker refuses the message', () {
      fakeAsync((async) {
        final (s, t) = open(async);
        t.autoAck = false;
        s.startRepeat((_) => req('a', 'x', 1), const Duration(seconds: 1));
        t.ack(1, accepted: false, reason: 'Not authorized');
        async.elapse(const Duration(seconds: 5));
        expect(s.repeating, isNull);
        expect(t.publishedRequests, hasLength(1));
        s.dispose();
      });
    });

    test('turning on read-only stops what is running', () {
      fakeAsync((async) {
        final (s, t) = open(async);
        s.startRepeat((_) => req('a'), const Duration(seconds: 1));
        s.profile = s.profile.copy()..readOnly = true;
        async.elapse(const Duration(seconds: 3));
        expect(s.automations, isEmpty);
        expect(t.publishedRequests, hasLength(1));
        s.dispose();
      });
    });
  });

  test('a refused retained delete keeps the topic', () {
    fakeAsync((async) {
      final (s, t) = open(async);
      t.autoAck = false;
      t.deliver('cfg', '1', retain: true);
      async.elapse(const Duration(milliseconds: 300));
      s.deleteRetained('cfg');
      t.ack(1, accepted: false, reason: 'Not authorized');
      async.elapse(const Duration(milliseconds: 300));
      expect(s.tree.find('cfg'), isNotNull);
      s.deleteRetained('cfg');
      t.ack(2);
      async.elapse(const Duration(milliseconds: 300));
      expect(s.tree.find('cfg'), isNull);
      s.dispose();
    });
  });

  test('a client ID in use elsewhere is reported and can be replaced', () {
    fakeAsync((async) {
      final (s, t) = open(async);
      t.sessionTakenOver = true;
      t.drop('Session taken over');
      async.flushMicrotasks();
      expect(s.clientIdTaken, isTrue);
      final before = s.profile.clientId;
      s.useNewClientId();
      async.elapse(const Duration(seconds: 1));
      expect(s.profile.clientId, isNot(before));
      expect(s.clientIdTaken, isFalse);
      expect(s.isConnected, isTrue);
      s.dispose();
    });
  });
}
