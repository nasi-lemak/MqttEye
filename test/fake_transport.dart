import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:mqtteye/core/topic_matcher.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

/// In-memory stand-in for a broker connection.
class FakeTransport extends MqttTransport {
  FakeTransport(super.profile, {this.failWith, this.connectDelay});

  static final List<FakeTransport> created = [];

  static MqttTransport factory(ConnectionProfile p) {
    final t = FakeTransport(p, failWith: nextFailure);
    created.add(t);
    return t;
  }

  static String? nextFailure;

  final String? failWith;
  final Duration? connectDelay;
  bool connected = false;
  String? clientId;
  final List<SubscriptionSpec> subscribed = [];
  final List<String> unsubscribed = [];
  final List<PublishRequest> publishedRequests = [];

  @override
  Future<void> doConnect(String clientId) async {
    if (connectDelay != null) await Future<void>.delayed(connectDelay!);
    if (failWith != null) throw MqttConnectError(failWith!);
    this.clientId = clientId;
    connected = true;
  }

  @override
  void subscribe(SubscriptionSpec spec) {
    subscribed.add(spec);
    scheduleMicrotask(() => onSubscribeResult?.call(spec.filter, true));
  }

  @override
  void unsubscribe(String filter) => unsubscribed.add(filter);

  /// Acknowledge QoS 1/2 publishes right away, like a healthy broker.
  bool autoAck = true;
  int _packetId = 0;

  void ack(
    int id, {
    bool accepted = true,
    String? reason,
    bool noSubscribers = false,
  }) => onPublishResult?.call(
    id,
    PublishAck(
      accepted: accepted,
      reason: reason,
      noSubscribers: noSubscribers,
    ),
  );

  @override
  int? doPublish(PublishRequest request) {
    publishedRequests.add(request);
    final id = request.qos > 0 ? ++_packetId : null;
    if (id != null && autoAck) scheduleMicrotask(() => ack(id));
    // Echo back like a broker would if we are subscribed.
    if (subscribed.any((s) => TopicMatcher.matches(s.filter, request.topic))) {
      deliver(
        request.topic,
        utf8.decode(request.payload, allowMalformed: true),
      );
    }
    return id;
  }

  @override
  void disconnectClient() => connected = false;

  void deliver(String topic, String payload, {bool retain = false}) {
    emit(
      IncomingMessage(
        topic: topic,
        payload: Uint8List.fromList(utf8.encode(payload)),
        qos: 0,
        retain: retain,
      ),
    );
  }

  void drop([String reason = 'Connection lost']) => connectionLost(reason);
}
