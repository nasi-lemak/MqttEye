// End-to-end tests of the MQTT transports against a real broker.
//
// Skipped unless MQTTEYE_TEST_BROKER is set; see tool/test_broker/start.sh.
@Tags(['integration'])
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

final host = Platform.environment['MQTTEYE_TEST_BROKER'];
final caPath = Platform.environment['MQTTEYE_TEST_CA'];

const tcpPort = 18830, wsPort = 18831, tlsPort = 18832, wssPort = 18833;
const authPort = 18834;

String randomTopic() => 'it/${Random().nextInt(1 << 31)}';

ConnectionProfile profile(
  MqttVersion v,
  MqttProtocol proto,
  int port, {
  bool untrusted = false,
  bool withCa = false,
}) => ConnectionProfile(
  host: host ?? '127.0.0.1',
  port: port,
  protocol: proto,
  version: v,
  wsPath: '/',
  connectTimeout: 5,
  allowUntrusted: untrusted,
  caCertPem: withCa ? File(caPath!).readAsStringSync() : '',
  subscriptions: [],
);

Future<MqttTransport> connected(ConnectionProfile p) async {
  final t = MqttTransport.forProfile(p);
  await t.connect(ConnectionProfile.generateClientId());
  return t;
}

/// Subscribes, waits for the ack, publishes and returns the first message.
Future<IncomingMessage> roundTrip(
  MqttTransport t, {
  Map<String, String> props = const {},
  String? contentType,
}) async {
  final topic = randomTopic();
  final subscribed = Completer<void>();
  t.onSubscribeResult = (f, ok) {
    if (f == '$topic/#' && !subscribed.isCompleted) subscribed.complete();
  };
  final first = t.messages.first;
  t.subscribe(SubscriptionSpec(filter: '$topic/#', qos: 1));
  await subscribed.future.timeout(const Duration(seconds: 5));
  t.publish(
    PublishRequest(
      topic: '$topic/value',
      payload: Uint8List.fromList(utf8.encode('{"t": 21.5}')),
      qos: 1,
      userProperties: props,
      contentType: contentType,
    ),
  );
  return first.timeout(const Duration(seconds: 5));
}

void main() {
  final skip = host == null ? 'MQTTEYE_TEST_BROKER not set' : null;

  for (final v in MqttVersion.values) {
    group('MQTT ${v.label}', () {
      test('TCP round trip', () async {
        final t = await connected(profile(v, MqttProtocol.tcp, tcpPort));
        final m = await roundTrip(t);
        expect(m.topic, endsWith('/value'));
        expect(utf8.decode(m.payload), '{"t": 21.5}');
        expect(m.qos, 1);
        t.dispose();
      });

      test('WebSocket round trip', () async {
        final t = await connected(profile(v, MqttProtocol.ws, wsPort));
        final m = await roundTrip(t);
        expect(utf8.decode(m.payload), '{"t": 21.5}');
        t.dispose();
      });

      test('TLS with private CA', () async {
        final t = await connected(
          profile(v, MqttProtocol.tls, tlsPort, withCa: true),
        );
        await roundTrip(t);
        t.dispose();
      });

      test('TLS allowing untrusted certificate', () async {
        final t = await connected(
          profile(v, MqttProtocol.tls, tlsPort, untrusted: true),
        );
        await roundTrip(t);
        t.dispose();
      });

      test('TLS rejects unknown CA', () async {
        final t = MqttTransport.forProfile(
          profile(v, MqttProtocol.tls, tlsPort),
        );
        await expectLater(
          t.connect('mqtteye-it'),
          throwsA(
            isA<MqttConnectError>().having(
              (e) => e.message.toLowerCase(),
              'message',
              contains('tls'),
            ),
          ),
        );
        t.dispose();
      });

      test('Secure WebSocket with private CA', () async {
        final t = await connected(
          profile(v, MqttProtocol.wss, wssPort, withCa: true),
        );
        await roundTrip(t);
        t.dispose();
      });

      test('retained messages are flagged', () async {
        final topic = randomTopic();
        final pub = await connected(profile(v, MqttProtocol.tcp, tcpPort));
        pub.publish(
          PublishRequest(
            topic: topic,
            payload: Uint8List.fromList(utf8.encode('kept')),
            qos: 1,
            retain: true,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 300));

        final sub = await connected(profile(v, MqttProtocol.tcp, tcpPort));
        final first = sub.messages.first;
        sub.subscribe(SubscriptionSpec(filter: topic));
        final m = await first.timeout(const Duration(seconds: 5));
        expect(m.retain, isTrue);
        expect(utf8.decode(m.payload), 'kept');

        // Clean up the retained message.
        pub.publish(
          PublishRequest(topic: topic, payload: Uint8List(0), retain: true),
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));
        pub.dispose();
        sub.dispose();
      });

      test('bad credentials are reported', () async {
        final p = profile(v, MqttProtocol.tcp, authPort)
          ..username = 'alice'
          ..password = 'wrong';
        final t = MqttTransport.forProfile(p);
        await expectLater(
          t.connect('mqtteye-it'),
          throwsA(
            isA<MqttConnectError>().having(
              (e) => e.message,
              'message',
              contains('Broker refused connection'),
            ),
          ),
        );
        t.dispose();
      });

      test('valid credentials connect', () async {
        final p = profile(v, MqttProtocol.tcp, authPort)
          ..username = 'alice'
          ..password = 'wonderland';
        final t = await connected(p);
        await roundTrip(t);
        t.dispose();
      });

      test('detects connection loss on session takeover', () async {
        final p = profile(v, MqttProtocol.tcp, tcpPort);
        final a = MqttTransport.forProfile(p);
        final lost = Completer<String>();
        a.onConnectionLost = lost.complete;
        await a.connect('mqtteye-takeover-${v.name}');
        final b = MqttTransport.forProfile(p);
        await b.connect('mqtteye-takeover-${v.name}');
        final reason = await lost.future.timeout(const Duration(seconds: 5));
        expect(reason, isNotEmpty);
        a.dispose();
        b.dispose();
      });
    }, skip: skip);
  }

  test('MQTT 5 user properties and content type', () async {
    final t = await connected(
      profile(MqttVersion.v5, MqttProtocol.tcp, tcpPort),
    );
    final m = await roundTrip(
      t,
      props: {'source': 'mqtteye', 'n': '1'},
      contentType: 'application/json',
    );
    expect(m.userProperties, {'source': 'mqtteye', 'n': '1'});
    expect(m.contentType, 'application/json');
    t.dispose();
  }, skip: skip);

  test('BrokerSession reconnects after takeover and resubscribes', () async {
    final p = profile(MqttVersion.v311, MqttProtocol.tcp, tcpPort)
      ..clientId = 'mqtteye-session-it'
      ..subscriptions = [SubscriptionSpec(filter: 'it/session/#')];
    final s = BrokerSession(profile: p);
    await s.connect();
    expect(s.state, SessionState.connected);

    // Kick the session off the broker by reusing its client id.
    final intruder = MqttTransport.forProfile(p);
    await intruder.connect('mqtteye-session-it');
    await _until(() => s.state == SessionState.reconnecting);
    intruder.dispose();

    await _until(
      () => s.state == SessionState.connected,
      timeout: const Duration(seconds: 10),
    );
    expect(s.stats.reconnects, 1);
    await _until(
      () => s.subscriptionStatus('it/session/#') == SubscriptionStatus.active,
    );

    final pub = await connected(
      profile(MqttVersion.v311, MqttProtocol.tcp, tcpPort),
    );
    pub.publish(
      PublishRequest(
        topic: 'it/session/x',
        payload: Uint8List.fromList(utf8.encode('1')),
      ),
    );
    await _until(() => s.tree.find('it/session/x') != null);
    pub.dispose();
    await s.disconnect();
    s.dispose();
  }, skip: skip);
}

Future<void> _until(
  bool Function() cond, {
  Duration timeout = const Duration(seconds: 5),
}) async {
  final end = DateTime.now().add(timeout);
  while (!cond()) {
    if (DateTime.now().isAfter(end)) throw TimeoutException('condition');
    await Future<void>.delayed(const Duration(milliseconds: 50));
  }
}
