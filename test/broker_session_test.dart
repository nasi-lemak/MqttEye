import 'dart:convert';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

import 'fake_transport.dart';

/// Lets the transport's asynchronous message stream deliver.
Future<void> settle() => Future<void>.delayed(Duration.zero);

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  BrokerSession newSession({bool autoReconnect = true}) => BrokerSession(
    profile: ConnectionProfile(
      host: 'localhost',
      autoReconnect: autoReconnect,
      subscriptions: [
        SubscriptionSpec(filter: '#'),
        SubscriptionSpec(filter: 'off/#', enabled: false),
      ],
    ),
    transportFactory: FakeTransport.factory,
  );

  test(
    'connects, subscribes to enabled filters and ingests messages',
    () async {
      final s = newSession();
      await s.connect();
      expect(s.state, SessionState.connected);
      final t = FakeTransport.created.single;
      expect(t.subscribed.map((e) => e.filter), ['#']);
      await Future<void>.delayed(Duration.zero);
      expect(s.subscriptionStatus('#'), SubscriptionStatus.active);
      expect(s.subscriptionStatus('off/#'), SubscriptionStatus.inactive);

      t.deliver('a/b', '{"v": 1}', retain: true);
      t.deliver('a/c', 'hi');
      await settle();
      expect(s.tree.topicCount, 2);
      expect(s.streamLength, 2);
      expect(s.stats.messagesIn, 2);
      expect(s.tree.find('a/b')!.last!.retain, isTrue);
      s.dispose();
    },
  );

  test('connect failure surfaces the error', () async {
    FakeTransport.nextFailure = 'Broker refused connection: not authorized';
    final s = newSession();
    await s.connect();
    expect(s.state, SessionState.disconnected);
    expect(s.error, contains('not authorized'));
    expect(s.events.last.level, EventLevel.error);
    s.dispose();
  });

  test('publish records outgoing message and echoes', () async {
    final s = newSession();
    await s.connect();
    s.publish(
      PublishRequest(
        topic: 'x/y',
        payload: Uint8List.fromList(utf8.encode('42')),
      ),
    );
    expect(s.stats.messagesOut, 1);
    expect(s.published.first.outgoing, isTrue);
    await settle();
    // Echo received because we are subscribed to '#'.
    expect(s.tree.find('x/y')!.last!.decoded.text, '42');
    expect(
      () => s.publish(PublishRequest(topic: 'a/+', payload: Uint8List(0))),
      throwsArgumentError,
    );
    s.dispose();
  });

  test('publish while disconnected throws', () {
    final s = newSession();
    expect(
      () => s.publish(PublishRequest(topic: 'a', payload: Uint8List(0))),
      throwsStateError,
    );
    s.dispose();
  });

  test('deleteRetained publishes an empty retained message', () async {
    final s = newSession();
    await s.connect();
    final t = FakeTransport.created.single;
    t.deliver('dev/1/state', 'on', retain: true);
    t.deliver('dev/2/state', 'off', retain: true);
    t.deliver('dev/2/live', 'x');
    await settle();
    final n = s.deleteRetainedSubtree(s.tree.find('dev')!);
    expect(n, 2);
    final cleared = t.publishedRequests.where((r) => r.retain);
    // Asked with QoS 1, and nothing disappears before the broker agreed.
    expect(cleared.every((r) => r.qos == 1), isTrue);
    expect(s.tree.find('dev/1/state'), isNotNull);
    await settle();
    expect(cleared.map((r) => r.topic), ['dev/1/state', 'dev/2/state']);
    expect(cleared.every((r) => r.payload.isEmpty), isTrue);
    expect(s.tree.find('dev/1'), isNull);
    expect(s.tree.find('dev/2/live'), isNotNull);
    s.dispose();
  });

  test('subscription management', () async {
    final s = newSession();
    await s.connect();
    final t = FakeTransport.created.single;
    s.addSubscription(SubscriptionSpec(filter: 'new/+', qos: 1));
    expect(t.subscribed.last.filter, 'new/+');
    expect(s.profile.subscriptions.any((e) => e.filter == 'new/+'), isTrue);
    s.setSubscriptionEnabled('new/+', false);
    expect(t.unsubscribed, ['new/+']);
    s.removeSubscription('#');
    expect(t.unsubscribed, ['new/+', '#']);
    expect(s.profile.subscriptions.map((e) => e.filter), ['off/#', 'new/+']);
    s.dispose();
  });

  test('reconnects with back-off after the connection drops', () {
    fakeAsync((async) {
      final s = newSession();
      s.connect();
      async.flushMicrotasks();
      expect(s.state, SessionState.connected);
      FakeTransport.created.single.drop();
      expect(s.state, SessionState.reconnecting);
      expect(s.nextReconnectAt, isNotNull);

      async.elapse(const Duration(seconds: 1));
      async.flushMicrotasks();
      expect(FakeTransport.created.length, 2);
      expect(s.state, SessionState.connected);
      expect(s.stats.reconnects, 1);
      // Subscriptions are restored on the new connection.
      expect(FakeTransport.created.last.subscribed.map((e) => e.filter), ['#']);
      s.dispose();
    });
  });

  test('many reconnects leave one connection and one of each answer', () {
    fakeAsync((async) {
      final s = newSession();
      s.connect();
      async.flushMicrotasks();
      for (var i = 0; i < 50; i++) {
        FakeTransport.created.last.drop();
        async.elapse(const Duration(minutes: 2));
        expect(s.state, SessionState.connected, reason: 'round $i');
      }
      expect(s.stats.reconnects, 50);
      expect(FakeTransport.created, hasLength(51));
      expect(FakeTransport.created.where((t) => t.connected), hasLength(1));

      // A late message from an old connection must not count.
      FakeTransport.created.first.deliver('late', 'x');
      FakeTransport.created.last.deliver('now', 'x');
      async.flushMicrotasks();
      expect(s.tree.find('late'), isNull);
      expect(s.tree.find('now')?.messageCount, 1);
      s.dispose();
      expect(async.pendingTimers, isEmpty);
    });
  });

  test('no reconnect when disabled', () async {
    final s = newSession(autoReconnect: false);
    await s.connect();
    FakeTransport.created.single.drop();
    expect(s.state, SessionState.disconnected);
    expect(s.error, 'Connection lost');
    s.dispose();
  });

  test('user disconnect cancels pending reconnect', () {
    fakeAsync((async) {
      final s = newSession();
      s.connect();
      async.flushMicrotasks();
      FakeTransport.created.single.drop();
      s.disconnect();
      async.elapse(const Duration(seconds: 60));
      expect(FakeTransport.created.length, 1);
      expect(s.state, SessionState.disconnected);
      s.dispose();
    });
  });

  test('pins and templates notify profile changes', () {
    var changes = 0;
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
      onProfileChanged: (_) => changes++,
    );
    s.togglePin('a/b');
    expect(s.isPinned('a/b'), isTrue);
    s.togglePin('a/b');
    expect(s.isPinned('a/b'), isFalse);
    s.saveTemplate(PublishTemplate(name: 'on', topic: 'lamp/set'));
    expect(s.profile.templates.single.name, 'on');
    expect(changes, 3);
    s.dispose();
  });

  test('stream is bounded', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      streamLimit: 5,
      transportFactory: FakeTransport.factory,
    );
    await s.connect();
    for (var i = 0; i < 20; i++) {
      FakeTransport.created.single.deliver('t', '$i');
    }
    await settle();
    expect(s.streamLength, 5);
    expect(s.stream.first.decoded.text, '15');
    s.dispose();
  });
}
