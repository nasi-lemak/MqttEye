import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/ui/screens/publish_tab.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

import 'fake_transport.dart';

/// Answers requests on `svc/req`, first with a stray reply carrying other
/// correlation data, then with the real one.
class ResponderTransport extends FakeTransport {
  ResponderTransport(super.profile);

  bool silent = false;

  @override
  int? doPublish(PublishRequest request) {
    final id = super.doPublish(request);
    if (request.topic != 'svc/req' || silent) return id;
    for (final corr in ['other', null]) {
      emit(
        IncomingMessage(
          topic: request.responseTopic!,
          payload: Uint8List.fromList(utf8.encode(corr ?? 'pong')),
          qos: 1,
          retain: false,
          correlationData: corr == null
              ? request.correlationData
              : Uint8List.fromList(utf8.encode(corr)),
        ),
      );
    }
    return id;
  }
}

void main() {
  late ResponderTransport transport;

  BrokerSession newSession(List<SubscriptionSpec> subs) => BrokerSession(
    profile: ConnectionProfile(
      host: 'localhost',
      version: MqttVersion.v5,
      subscriptions: subs,
    ),
    transportFactory: (p) => transport = ResponderTransport(p),
  );

  PublishRequest req(String responseTopic) => PublishRequest(
    topic: 'svc/req',
    payload: Uint8List.fromList(utf8.encode('ping')),
    responseTopic: responseTopic,
    correlationData: Uint8List.fromList(utf8.encode('abc')),
  );

  test('waits for the reply with matching correlation data', () async {
    final s = newSession([]);
    await s.connect();
    final reply = await s.request(req('reply/1'));
    expect(utf8.decode(reply.payload), 'pong');
    expect(utf8.decode(reply.correlationData!), 'abc');
    // Temporary subscription is removed again.
    expect(transport.subscribed.map((e) => e.filter), ['reply/1']);
    expect(transport.unsubscribed, ['reply/1']);
    expect(s.profile.subscriptions, isEmpty);
    s.dispose();
  });

  test('reuses an existing subscription that covers the reply', () async {
    final s = newSession([SubscriptionSpec(filter: '#')]);
    await s.connect();
    await Future<void>.delayed(Duration.zero);
    final reply = await s.request(req('reply/2'));
    expect(utf8.decode(reply.payload), 'pong');
    expect(transport.subscribed.map((e) => e.filter), ['#']);
    expect(transport.unsubscribed, isEmpty);
    s.dispose();
  });

  test('times out without a responder', () async {
    final s = newSession([]);
    await s.connect();
    transport.silent = true;
    await expectLater(
      s.request(req('reply/3'), timeout: const Duration(milliseconds: 100)),
      throwsA(isA<TimeoutException>()),
    );
    expect(transport.unsubscribed, ['reply/3']);
    s.dispose();
  });

  test('rejects wildcard response topics', () async {
    final s = newSession([]);
    await s.connect();
    expect(() => s.request(req('reply/#')), throwsArgumentError);
    s.dispose();
  });

  testWidgets('Reply pre-fills response topic and correlation data', (
    tester,
  ) async {
    final s = newSession([]);
    final request = MqttMessageRecord(
      id: 1,
      topic: 'svc/req',
      payload: Uint8List(0),
      qos: 1,
      retain: false,
      timestamp: DateTime.now(),
      responseTopic: 'svc/reply/7',
      correlationData: Uint8List.fromList(utf8.encode('c-42')),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PublishForm(session: s, replyTo: request),
          ),
        ),
      ),
    );
    expect(find.widgetWithText(TextField, 'svc/reply/7'), findsOneWidget);
    expect(find.widgetWithText(TextField, 'c-42'), findsOneWidget);
    s.dispose();
  });
}
