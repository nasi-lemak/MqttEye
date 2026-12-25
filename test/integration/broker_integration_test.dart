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
import 'package:mqtteye/core/broker_sys.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

final host = Platform.environment['MQTTEYE_TEST_BROKER'];
final caPath = Platform.environment['MQTTEYE_TEST_CA'];

const tcpPort = 18830, wsPort = 18831, tlsPort = 18832, wssPort = 18833;
const authPort = 18834, mtlsPort = 18835;
final clientDir = Platform.environment['MQTTEYE_TEST_CLIENT_DIR'];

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

      test('TLS with ALPN (as for AWS IoT on 443)', () async {
        final p = profile(v, MqttProtocol.tls, tlsPort, withCa: true)
          ..alpn = 'x-amzn-mqtt-ca';
        final t = await connected(p);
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
              contains('certificate of the broker is not trusted'),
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

  group(
    'mutual TLS',
    () {
      ConnectionProfile mtls(MqttVersion v) =>
          profile(v, MqttProtocol.tls, mtlsPort, withCa: true);

      for (final v in MqttVersion.values) {
        test('MQTT ${v.label} rejects a client without certificate', () async {
          final t = MqttTransport.forProfile(mtls(v));
          await expectLater(
            t.connect('mqtteye-mtls'),
            throwsA(isA<MqttConnectError>()),
          );
          t.dispose();
        });

        test('MQTT ${v.label} with PEM certificate and key', () async {
          final p = mtls(v)
            ..clientCertPem = File('$clientDir/client.crt').readAsStringSync()
            ..clientKeyPem = File('$clientDir/client.key').readAsStringSync();
          final t = await connected(p);
          await roundTrip(t);
          t.dispose();
        });

        test('MQTT ${v.label} with PKCS#12 bundle', () async {
          final p = mtls(v)
            ..clientP12 = base64Encode(
              File('$clientDir/client.p12').readAsBytesSync(),
            )
            ..clientKeyPassword = 'secret';
          final t = await connected(p);
          await roundTrip(t);
          t.dispose();
        });
      }
    },
    skip:
        skip ?? (clientDir == null ? 'MQTTEYE_TEST_CLIENT_DIR not set' : null),
  );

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

  test('MQTT 5 request / response through BrokerSession', () async {
    // A responder that echoes requests to their response topic.
    final responder = await connected(
      profile(MqttVersion.v5, MqttProtocol.tcp, tcpPort),
    );
    final service = randomTopic();
    final ready = Completer<void>();
    responder.onSubscribeResult = (f, ok) => ready.complete();
    responder.messages.listen((m) {
      responder.publish(
        PublishRequest(
          topic: m.responseTopic!,
          payload: Uint8List.fromList(
            utf8.encode('re: ${utf8.decode(m.payload)}'),
          ),
          qos: 1,
          correlationData: m.correlationData,
        ),
      );
    });
    responder.subscribe(SubscriptionSpec(filter: service, qos: 1));
    await ready.future.timeout(const Duration(seconds: 5));

    final s = BrokerSession(
      profile: profile(MqttVersion.v5, MqttProtocol.tcp, tcpPort),
    );
    await s.connect();
    final reply = await s.request(
      PublishRequest(
        topic: service,
        payload: Uint8List.fromList(utf8.encode('ping')),
        qos: 1,
        responseTopic: '$service/reply',
        correlationData: Uint8List.fromList([1, 2, 3]),
      ),
    );
    expect(utf8.decode(reply.payload), 're: ping');
    expect(reply.correlationData, [1, 2, 3]);
    s.dispose();
    responder.dispose();
  }, skip: skip);

  test('auto-responder answers a real client without looping', () async {
    final base = randomTopic();
    final p = profile(MqttVersion.v311, MqttProtocol.tcp, tcpPort)
      ..subscriptions = [SubscriptionSpec(filter: '$base/#')]
      ..responders = [
        ResponderRule(
          when: AlertRule(
            topicFilter: '$base/+/get',
            condition: AlertCondition.any,
          ),
          // Replies land under the same subscription, so the echo returns.
          replyTopic: '$base/{{topic:-2}}/state',
          replyPayload: '{"device": "{{topic:-2}}", "n": {{counter}}}',
        ),
      ];
    final s = BrokerSession(profile: p);
    await s.connect();
    await _until(
      () => s.subscriptionStatus('$base/#') == SubscriptionStatus.active,
    );
    final client = await connected(
      profile(MqttVersion.v311, MqttProtocol.tcp, tcpPort),
    );
    final ready = Completer<void>();
    client.onSubscribeResult = (f, ok) => ready.complete();
    final replies = <String>[];
    client.messages.listen((m) => replies.add(utf8.decode(m.payload)));
    client.subscribe(SubscriptionSpec(filter: '$base/+/state'));
    await ready.future.timeout(const Duration(seconds: 5));
    client.publish(
      PublishRequest(topic: '$base/lamp/get', payload: Uint8List(0)),
    );
    await _until(() => replies.isNotEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 500));
    expect(replies, ['{"device": "lamp", "n": 1}']);
    s.dispose();
    client.dispose();
  }, skip: skip);

  test(r'reads broker statistics from $SYS', () async {
    final p = profile(MqttVersion.v311, MqttProtocol.tcp, tcpPort)
      ..subscriptions = [SubscriptionSpec(filter: r'$SYS/#')];
    final s = BrokerSession(profile: p);
    await s.connect();
    await _until(
      () => BrokerSys.read(s.tree).any((v) => v.metric.label == 'Version'),
      timeout: const Duration(seconds: 15),
    );
    final v = {for (final x in BrokerSys.read(s.tree)) x.metric.label: x};
    expect(v['Version']!.formatted, contains('mosquitto'));
    s.dispose();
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
