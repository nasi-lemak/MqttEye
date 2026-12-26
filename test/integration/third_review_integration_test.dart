// Faults the third review found, reproduced against a real broker.
@Tags(['integration'])
library;

import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/diagnostics.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

final host = Platform.environment['MQTTEYE_TEST_BROKER'];

ConnectionProfile profile(
  MqttVersion v, {
  int port = 18830,
  String clientId = '',
  LastWill? will,
  List<SubscriptionSpec>? subscriptions,
}) => ConnectionProfile(
  host: host ?? '127.0.0.1',
  port: port,
  version: v,
  clientId: clientId.isEmpty ? ConnectionProfile.generateClientId() : clientId,
  connectTimeout: 5,
  will: will,
  subscriptions: subscriptions ?? [],
);

Future<void> until(bool Function() done, {int seconds = 8}) async {
  final clock = Stopwatch()..start();
  while (!done()) {
    if (clock.elapsed.inSeconds >= seconds) fail('timed out');
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

PublishRequest message(String topic, {int qos = 0}) =>
    PublishRequest(topic: topic, payload: Uint8List.fromList([49]), qos: qos);

/// Passes traffic on until told to swallow it, like a phone that changed
/// networks: nobody closes the connection, but nothing arrives any more.
class DeadEndProxy {
  late final ServerSocket _server;
  final _sockets = <Socket>[];
  bool dead = false;
  int get port => _server.port;

  Future<void> start() async {
    _server = await ServerSocket.bind('127.0.0.1', 0);
    _server.listen((a) async {
      final b = await Socket.connect(host!, 18830);
      _sockets.addAll([a, b]);
      for (final (from, to) in [(a, b), (b, a)]) {
        late final StreamSubscription<Uint8List> sub;
        sub = from.listen(
          (d) {
            if (dead) return;
            if (from == a) received.addAll(d.take(100));
            if (from == b && delay > Duration.zero) {
              final wait = delay;
              delay = Duration.zero;
              sub.pause(Future<void>.delayed(wait));
              Timer(wait, () => to.add(d));
              return;
            }
            to.add(d);
            if (uplink case final rate? when from == a) {
              sub.pause(
                Future<void>.delayed(
                  Duration(microseconds: d.length * 1000000 ~/ rate),
                ),
              );
            }
          },
          onError: (_) {},
          onDone: () => dead ? null : to.destroy(),
        );
        to.done.ignore();
      }
    });
  }

  /// How long the first answer of the broker takes.
  Duration delay = Duration.zero;

  /// What arrived from the app.
  final received = <int>[];

  /// Bytes a second towards the broker, like a poor mobile connection.
  int? uplink;

  Future<void> stop() async {
    for (final s in _sockets) {
      s.destroy();
    }
    await _server.close();
  }
}

void main() {
  final skip = host == null ? 'MQTTEYE_TEST_BROKER not set' : null;
  final sessions = <BrokerSession>[];
  BrokerSession open(ConnectionProfile p) {
    final s = BrokerSession(profile: p);
    sessions.add(s);
    return s;
  }

  tearDown(() async {
    for (final s in sessions) {
      await s.disconnect();
      s.dispose();
    }
    sessions.clear();
  });

  for (final v in MqttVersion.values) {
    group('MQTT ${v.label}', skip: skip, () {
      test('a connection check leaves the open connection and its last will '
          'alone', () async {
        final topic = 'review3/will/${v.name}';
        final watcher = open(
          profile(v, subscriptions: [SubscriptionSpec(filter: topic)]),
        );
        await watcher.connect();
        final p = profile(
          v,
          clientId: 'review3-${v.name}',
          will: LastWill(enabled: true, topic: topic, payload: 'offline'),
        );
        final live = open(p);
        await live.connect();
        await until(
          () => watcher.subscriptionStatus(topic) == SubscriptionStatus.active,
        );

        final d = ConnectionDiagnostics(p, clientIdInUse: () => true);
        await d.run();
        expect(d.passed, isTrue, reason: d.report());
        await Future<void>.delayed(const Duration(milliseconds: 500));
        expect(live.state, SessionState.connected);
        expect(live.stats.reconnects, 0);
        expect(watcher.tree.find(topic)?.last, isNull);
      });

      test('a changed QoS reaches the broker', () async {
        final topic = 'review3/qos/${v.name}';
        final s = open(
          profile(v, subscriptions: [SubscriptionSpec(filter: topic)]),
        );
        await s.connect();
        bool active() =>
            s.subscriptionStatus(topic) == SubscriptionStatus.active;
        await until(active);
        s.addSubscription(SubscriptionSpec(filter: topic, qos: 2));
        expect(s.subscriptionStatus(topic), SubscriptionStatus.pending);
        await until(active);
        s.publish(message(topic, qos: 2));
        await until(() => s.tree.find(topic)?.last != null);
        expect(s.tree.find(topic)!.last!.qos, 2);
      });

      test(
        'switching a subscription off before it is confirmed holds',
        () async {
          final topic = 'review3/off/${v.name}';
          final s = open(profile(v));
          await s.connect();
          s.addSubscription(SubscriptionSpec(filter: topic));
          s.setSubscriptionEnabled(topic, false);
          await Future<void>.delayed(const Duration(milliseconds: 300));
          expect(s.subscriptionStatus(topic), SubscriptionStatus.inactive);
          final other = open(profile(v));
          await other.connect();
          other.publish(message(topic, qos: 1));
          await Future<void>.delayed(const Duration(milliseconds: 300));
          expect(s.tree.find(topic)?.last, isNull);
        },
      );

      test('a slow answer to the login is waited for, and the broker knows '
          'the keep-alive', () async {
        final proxy = DeadEndProxy()..delay = const Duration(seconds: 3);
        await proxy.start();
        addTearDown(proxy.stop);
        final s = open(profile(v, port: proxy.port));
        await s.connect();
        expect(s.error, isNull);
        expect(s.isConnected, isTrue);
        // CONNECT: header, length, "MQTT", version, flags, keep-alive.
        expect(proxy.received[0], 0x10);
        expect(proxy.received[10] << 8 | proxy.received[11], 60);
      });

      test('a broker that never answers the login is described in plain '
          'words', () async {
        final proxy = DeadEndProxy()..dead = true;
        await proxy.start();
        addTearDown(proxy.stop);
        final p = profile(v, port: proxy.port)
          ..connectTimeout = 2
          ..autoReconnect = false;
        final s = open(p);
        await s.connect();
        expect(s.isConnected, isFalse);
        expect(s.error, contains('did not answer'));
        expect(s.error, isNot(contains('Exception')));
      });

      test(
        'a large message on a slow connection is not taken for a dead line',
        () async {
          final proxy = DeadEndProxy()..uplink = 1000000;
          await proxy.start();
          addTearDown(proxy.stop);
          final timeout = MqttTransport.probeTimeout;
          final quiet = MqttTransport.quietBeforeProbe;
          addTearDown(() {
            MqttTransport.probeTimeout = timeout;
            MqttTransport.quietBeforeProbe = quiet;
          });
          MqttTransport.probeTimeout = const Duration(seconds: 1);
          MqttTransport.quietBeforeProbe = const Duration(milliseconds: 300);
          final s = open(profile(v, port: proxy.port));
          await s.connect();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          final sent = s.publish(
            PublishRequest(
              topic: 'review3/large/${v.name}',
              payload: Uint8List(8000000),
              qos: 1,
            ),
          );
          await Future<void>.delayed(const Duration(seconds: 1));
          // Asks again while the first message is still on its way.
          s.publish(message('review3/small/${v.name}'));
          await until(
            () => sent.delivery!.state == DeliveryState.acknowledged,
            seconds: 25,
          );
          expect(s.isConnected, isTrue);
          expect(s.stats.reconnects, 0);
        },
        timeout: const Timeout(Duration(seconds: 40)),
      );

      test('large payloads arrive exactly as sent, without a pause', () async {
        final s = open(
          profile(v)..subscriptions = [SubscriptionSpec(filter: 'exact/#')],
        );
        await s.connect();
        await until(
          () => s.subscriptionStatus('exact/#') == SubscriptionStatus.active,
        );
        // Around the limits of the packet's length field and of the shortcut
        // for small messages.
        for (final n in [0, 100, 4096, 4097, 16370, 16384, 2097152, 3000000]) {
          final topic = 'exact/ünï/$n';
          final data = Uint8List.fromList(
            List.generate(n, (i) => (i * 31 + n) & 255),
          );
          final clock = Stopwatch()..start();
          final r = s.publish(
            PublishRequest(
              topic: topic,
              payload: data,
              qos: n % 3,
              userProperties: v == MqttVersion.v5 ? {'a': 'b'} : const {},
              contentType: v == MqttVersion.v5 ? 'image/x' : null,
            ),
          );
          // It took 100 ms per MB.
          expect(clock.elapsedMilliseconds, lessThan(150));
          await until(() => s.tree.find(topic)?.last != null, seconds: 10);
          final got = s.tree.find(topic)!.last!;
          expect(got.payload, data);
          if (v == MqttVersion.v5) {
            expect(got.userProperties, {'a': 'b'});
            expect(got.contentType, 'image/x');
          }
          if (n % 3 > 0) {
            await until(() => r.delivery!.state == DeliveryState.acknowledged);
          }
        }
      });

      test('a line that dies while someone watches is noticed', () async {
        final proxy = DeadEndProxy();
        await proxy.start();
        addTearDown(proxy.stop);
        final timeout = MqttTransport.probeTimeout;
        addTearDown(() => MqttTransport.probeTimeout = timeout);
        MqttTransport.probeTimeout = const Duration(seconds: 1);
        final s = open(profile(v, port: proxy.port));
        await s.connect();
        await Future<void>.delayed(const Duration(milliseconds: 600));
        s.checkQuiet(const Duration(milliseconds: 500));
        await Future<void>.delayed(const Duration(milliseconds: 1500));
        expect(s.isConnected, isTrue);
        proxy.dead = true;
        s.checkQuiet(const Duration(milliseconds: 500));
        await until(() => !s.isConnected, seconds: 4);
      });

      test(
        'sending a lot earlier does not delay noticing a dead line',
        () async {
          final proxy = DeadEndProxy();
          await proxy.start();
          addTearDown(proxy.stop);
          final timeout = MqttTransport.probeTimeout;
          addTearDown(() => MqttTransport.probeTimeout = timeout);
          MqttTransport.probeTimeout = const Duration(seconds: 1);
          final s = open(profile(v, port: proxy.port));
          await s.connect();
          s.publish(
            PublishRequest(
              topic: 'review3/much/${v.name}',
              payload: Uint8List(1000000),
            ),
          );
          await Future<void>.delayed(const Duration(milliseconds: 500));
          // Answered: everything before it is out.
          s.checkAlive();
          await Future<void>.delayed(const Duration(milliseconds: 500));
          proxy.dead = true;
          s.checkAlive();
          await until(() => !s.isConnected, seconds: 4);
        },
      );

      test('a dead line is noticed within seconds after coming back', () async {
        MqttTransport.probeTimeout = const Duration(seconds: 1);
        addTearDown(
          () => MqttTransport.probeTimeout = const Duration(seconds: 10),
        );
        final proxy = DeadEndProxy();
        await proxy.start();
        addTearDown(proxy.stop);
        final s = open(profile(v, port: proxy.port));
        await s.connect();
        s.checkAlive();
        await Future<void>.delayed(const Duration(milliseconds: 1300));
        expect(s.state, SessionState.connected, reason: 'the broker answers');

        proxy.dead = true;
        s.checkAlive();
        await until(() => s.state != SessionState.connected, seconds: 3);
        expect(s.events.map((e) => e.message).join(), contains('no longer'));
      });
    });
  }

  test('Mosquitto\'s "session taken over" is understood', () async {
    final a = open(profile(MqttVersion.v5, clientId: 'review3-twin'));
    await a.connect();
    final b = open(profile(MqttVersion.v5, clientId: 'review3-twin'));
    await b.connect();
    await until(() => a.state != SessionState.connected);
    expect(a.clientIdTaken, isTrue);
  }, skip: skip);
}
