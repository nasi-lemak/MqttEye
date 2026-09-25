// Connection diagnostics against a real broker.
//
// Skipped unless MQTTEYE_TEST_BROKER is set; see tool/test_broker/start.sh.
@Tags(['integration'])
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/diagnostics.dart';

final host = Platform.environment['MQTTEYE_TEST_BROKER'];
final caPath = Platform.environment['MQTTEYE_TEST_CA'];

ConnectionProfile profile(
  MqttProtocol proto,
  int port, {
  bool withCa = false,
  MqttVersion version = MqttVersion.v311,
}) => ConnectionProfile(
  host: host ?? '127.0.0.1',
  port: port,
  protocol: proto,
  version: version,
  wsPath: '/',
  connectTimeout: 5,
  caCertPem: withCa ? File(caPath!).readAsStringSync() : '',
  subscriptions: [],
);

Future<ConnectionDiagnostics> check(ConnectionProfile p) async {
  final d = ConnectionDiagnostics(p);
  await d.run();
  return d;
}

void main() {
  final skip = host == null ? 'MQTTEYE_TEST_BROKER not set' : null;

  group('diagnostics', () {
    test('plain TCP passes every step', () async {
      final d = await check(profile(MqttProtocol.tcp, 18830));
      expect(d.passed, isTrue, reason: d.report());
      expect(d.tcp.status, StepStatus.ok);
      expect(d.tls.status, StepStatus.skipped);
      expect(d.ws.status, StepStatus.skipped);
      expect(d.mqtt.status, StepStatus.ok);
      expect(d.roundTrip.status, StepStatus.ok);
      expect(d.roundTrip.details.single, contains('Echo received'));
    });

    test('MQTT 5 over WebSocket passes', () async {
      final d = await check(
        profile(MqttProtocol.ws, 18831, version: MqttVersion.v5),
      );
      expect(d.passed, isTrue, reason: d.report());
      expect(d.ws.status, StepStatus.ok);
      expect(d.ws.details.single, contains('protocol: mqtt'));
    });

    test('TLS with CA shows the certificate', () async {
      final d = await check(profile(MqttProtocol.tls, 18832, withCa: true));
      expect(d.passed, isTrue, reason: d.report());
      expect(
        d.tls.details.join('\n'),
        allOf(contains('Subject'), contains('Issuer')),
      );
    });

    test('WSS with CA passes', () async {
      final d = await check(profile(MqttProtocol.wss, 18833, withCa: true));
      expect(d.passed, isTrue, reason: d.report());
    });

    test('untrusted certificate fails at TLS with a hint', () async {
      final d = await check(profile(MqttProtocol.tls, 18832));
      expect(d.passed, isFalse);
      expect(d.tls.status, StepStatus.failed);
      expect(d.tls.hint, contains('not trusted'));
      // Still shows what the server presented.
      expect(d.tls.details.join('\n'), contains('Issuer'));
      expect(d.mqtt.status, StepStatus.skipped);
    });

    test('TLS against a plain port explains the mismatch', () async {
      final d = await check(profile(MqttProtocol.tls, 18830, withCa: true));
      expect(d.tls.status, StepStatus.failed);
      expect(d.tls.hint, isNotNull);
    });

    test('closed port fails at TCP', () async {
      final d = await check(profile(MqttProtocol.tcp, 18899));
      expect(d.tcp.status, StepStatus.failed);
      expect(d.tcp.hint, contains('port 18899'));
      expect(d.mqtt.status, StepStatus.skipped);
    });

    test('bad credentials fail at MQTT connect', () async {
      final p = profile(MqttProtocol.tcp, 18834)
        ..username = 'alice'
        ..password = 'wrong';
      final d = await check(p);
      expect(d.tcp.status, StepStatus.ok);
      expect(d.mqtt.status, StepStatus.failed);
      expect(d.mqtt.hint, contains('credentials'));
      expect(d.roundTrip.status, StepStatus.skipped);
    });

    test('unknown host fails at DNS', () async {
      final d = await check(
        ConnectionProfile(host: 'no-such-host.invalid', subscriptions: []),
      );
      expect(d.dns.status, StepStatus.failed);
      expect(d.dns.hint, contains('resolved'));
    });
  }, skip: skip);
}
