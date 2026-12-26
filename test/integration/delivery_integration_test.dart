// What MqttEye says about published messages, checked against a real broker.
@Tags(['integration'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

final host = Platform.environment['MQTTEYE_TEST_BROKER'];
const tcpPort = 18830, restrictedPort = 18836;

String randomTopic() => 'it/${Random().nextInt(1 << 31)}';

PublishRequest req(String topic, String body, int qos, {bool retain = false}) =>
    PublishRequest(
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(body)),
      qos: qos,
      retain: retain,
    );

void main() {
  Future<BrokerSession> open(
    MqttVersion v, {
    int port = tcpPort,
    List<String> filters = const [],
    String? clientId,
  }) async {
    final s = BrokerSession(
      profile: ConnectionProfile(
        host: host!,
        port: port,
        version: v,
        clientId: clientId ?? '',
        subscriptions: [
          for (final f in filters) SubscriptionSpec(filter: f, qos: 2),
        ],
      ),
    );
    addTearDown(s.dispose);
    await s.connect();
    expect(s.state, SessionState.connected);
    for (final f in filters) {
      await until(() => s.subscriptionStatus(f) != SubscriptionStatus.pending);
    }
    return s;
  }

  for (final v in MqttVersion.values) {
    group('MQTT ${v.label}', () {
      test('QoS 0 is never called acknowledged', () async {
        final topic = randomTopic();
        final s = await open(v, filters: [topic]);
        final m = s.publish(req(topic, 'x', 0));
        await until(() => s.tree.find(topic)?.last != null);
        expect(m.delivery!.state, DeliveryState.sent);
      });

      for (final qos in [1, 2]) {
        test('QoS $qos waits for the broker', () async {
          final s = await open(v);
          final m = s.publish(req(randomTopic(), 'x', qos));
          expect(m.delivery!.state, DeliveryState.waiting);
          await until(() => m.delivery!.state != DeliveryState.waiting);
          expect(m.delivery!.state, DeliveryState.acknowledged);
          expect(m.delivery!.answeredAfter, isNotNull);
          expect(s.waitingForAck, 0);
        });

        test('QoS $qos to a topic that is not allowed', () async {
          final s = await open(v, port: restrictedPort);
          final m = s.publish(req('forbidden/topic', 'x', qos));
          await until(() => m.delivery!.state != DeliveryState.waiting);
          if (v == MqttVersion.v5) {
            expect(m.delivery!.state, DeliveryState.rejected);
            expect(m.delivery!.reason, isNotEmpty);
            // The connection survives and works on.
            final ok = s.publish(req(randomTopic(), 'x', qos));
            await until(() => ok.delivery!.state != DeliveryState.waiting);
            expect(ok.delivery!.state, DeliveryState.acknowledged);
          } else {
            // MQTT 3.1.1 has no way to refuse: the broker acknowledges and
            // drops the message. The app must not claim more than that.
            expect(m.delivery!.state, DeliveryState.acknowledged);
          }
          expect(s.isConnected, isTrue);
        });
      }

      test('a burst of QoS 1 messages is answered one by one', () async {
        final s = await open(v);
        final sent = [
          for (var i = 0; i < 300; i++) s.publish(req(randomTopic(), '$i', 1)),
        ];
        await until(() => s.waitingForAck == 0);
        expect(sent.map((m) => m.delivery!.state).toSet(), {
          DeliveryState.acknowledged,
        });
      });

      test('a subscription to a forbidden filter gets an answer', () async {
        final s = await open(v, port: restrictedPort, filters: ['forbidden/#']);
        // Mosquitto accepts the filter and leaves out what may not be read,
        // so the app can only say that the broker accepted it.
        expect(
          s.subscriptionStatus('forbidden/#'),
          isNot(SubscriptionStatus.pending),
        );
      });

      test('deleting a retained message really clears it', () async {
        final topic = randomTopic();
        final s = await open(v);
        final m = s.publish(req(topic, 'keep', 1, retain: true));
        await until(() => m.delivery!.state == DeliveryState.acknowledged);
        final before = await open(v, filters: [topic]);
        await until(() => before.tree.find(topic)?.last != null);
        expect(before.tree.find(topic)!.last!.retain, isTrue);

        final gone = s.publish(req(topic, '', 1, retain: true));
        await until(() => gone.delivery!.state == DeliveryState.acknowledged);
        final after = await open(v, filters: [topic]);
        await Future<void>.delayed(const Duration(milliseconds: 300));
        expect(after.tree.find(topic)?.last, isNull);
      });
    }, skip: host == null ? 'MQTTEYE_TEST_BROKER not set' : null);
  }

  test('losing the connection leaves unanswered messages undecided', () async {
    // A relay that stops passing on what the broker says.
    final relay = await ServerSocket.bind('127.0.0.1', 0);
    var mute = false;
    final sockets = <Socket>[];
    relay.listen((client) async {
      final broker = await Socket.connect(host, tcpPort);
      sockets.addAll([client, broker]);
      for (final x in [client, broker]) {
        unawaited(x.done.catchError((_) {}));
      }
      client.listen(broker.add, onError: (_) {}, onDone: broker.destroy);
      broker.listen(
        (d) {
          if (!mute) client.add(d);
        },
        onError: (_) {},
        onDone: client.destroy,
      );
    });
    final s = await open(MqttVersion.v311, port: relay.port);
    mute = true;
    final m = s.publish(req(randomTopic(), 'x', 1));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(m.delivery!.state, DeliveryState.waiting);
    for (final x in sockets) {
      x.destroy();
    }
    await until(() => !s.isConnected);
    expect(m.delivery!.state, DeliveryState.unknown);
    await relay.close();
  }, skip: host == null ? 'MQTTEYE_TEST_BROKER not set' : null);

  test(
    'two clients with one ID: the app notices that it keeps dropping out',
    () async {
      final id = 'mqtteye-dup-${Random().nextInt(1 << 31)}';
      final a = await open(MqttVersion.v311, clientId: id);
      final b = await open(MqttVersion.v311, clientId: id);
      await until(
        () => a.keepsDropping || b.keepsDropping,
        timeout: const Duration(seconds: 25),
      );
      // The offered way out works.
      final victim = a.keepsDropping ? a : b;
      await victim.useNewClientId();
      expect(victim.keepsDropping, isFalse);
      await until(
        () => a.isConnected && b.isConnected,
        timeout: const Duration(seconds: 10),
      );
    },
    timeout: const Timeout(Duration(seconds: 40)),
    skip: host == null ? 'MQTTEYE_TEST_BROKER not set' : null,
  );
}

Future<void> until(
  bool Function() cond, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (!cond()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}
