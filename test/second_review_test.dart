// What the independent second review (docs/ux-review.md, "R" findings) found.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';
import 'package:mqtteye/core/quiet_topics.dart';
import 'package:mqtteye/core/sparkplug.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:mqtteye/ui/screens/connections_screen.dart';
import 'package:mqtteye/ui/screens/kiosk_screen.dart';
import 'package:mqtteye/ui/screens/profile_editor_screen.dart';
import 'package:mqtteye/ui/screens/session_screen.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';
import 'package:mqtteye/ui/widgets/common.dart';
import 'package:mqtteye/ui/widgets/publish_safety.dart';

import 'fake_transport.dart';
import 'support/sample_data.dart';
import 'workspace_test.dart' show pumpApp, settle, tab;

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  ConnectionProfile plant() => ConnectionProfile(name: 'Plant', host: 'plant');

  BrokerSession open(FakeAsync async, [ConnectionProfile? p]) {
    final s = BrokerSession(
      profile: p ?? plant(),
      transportFactory: FakeTransport.factory,
    );
    s.connect();
    async.elapse(const Duration(milliseconds: 200));
    expect(s.isConnected, isTrue);
    return s;
  }

  PublishRequest request(String topic, String payload) => PublishRequest(
    topic: topic,
    payload: Uint8List.fromList(utf8.encode(payload)),
  );

  Future<void> leave(WidgetTester tester, void Function() dispose) async {
    await tester.pumpWidget(const SizedBox());
    dispose();
  }

  group('an unlocked production connection', () {
    testWidgets('lets single messages through, but nothing bigger', (
      tester,
    ) async {
      final (_, sessions, _) = await pumpApp(
        tester,
        profiles: [plant()..production = true],
      );
      await tester.tap(find.text('Plant'));
      await settle(tester);
      final s = sessions.sessions.single;
      final context = tester.element(find.byType(SessionScreen));

      // Locked: shows what would be sent.
      bool? answer;
      mayPublish(
        context,
        s,
        action: 'Publish?',
        request: request('valve/set', 'OPEN'),
      ).then((v) => answer = v);
      await tester.pumpAndSettle();
      expect(find.text('valve/set'), findsOneWidget);
      expect(find.text('OPEN'), findsOneWidget);
      expect(find.textContaining('not retained'), findsOneWidget);
      await tester.tap(find.byType(CheckboxListTile));
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
      await tester.pumpAndSettle();
      expect(answer, isTrue);

      // Unlocked and saying so.
      expect(find.textContaining('without asking'), findsOneWidget);
      expect(
        await mayPublish(context, s, action: '?', request: request('a', 'b')),
        isTrue,
      );

      // Commands, bulk and automatic publishing still ask.
      requestRebirth(context, s, 'spBv1.0/G/NDATA/Edge1');
      await tester.pumpAndSettle();
      expect(find.textContaining('command to the device'), findsOneWidget);
      expect(find.byType(CheckboxListTile), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(FakeTransport.created.last.publishedRequests, isEmpty);

      mayPublish(context, s, action: 'Run it?', automated: true);
      await tester.pumpAndSettle();
      expect(find.text('Run it?'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      // And it can be taken back.
      await tester.tap(find.text('Ask again'));
      await settle(tester);
      expect(s.needsConfirmation, isTrue);
      expect(find.textContaining('without asking'), findsNothing);
      await leave(tester, sessions.dispose);
    });

    test('locks itself in time, and the screen hears about it', () {
      fakeAsync((async) {
        final s = open(async, plant()..production = true);
        s.unlockProduction(const Duration(minutes: 5));
        expect(s.productionUnlockedUntil, isNotNull);
        var told = false;
        s.addListener(() => told = true);
        async.elapse(const Duration(minutes: 5));
        expect(s.productionUnlockedUntil, isNull);
        expect(told, isTrue);
        s.dispose();
      });
    });
  });

  test('silence while offline is not blamed on the device', () {
    fakeAsync((async) {
      final s = open(async);
      final start = DateTime.now().subtract(const Duration(seconds: 10));
      for (var i = 0; i < 5; i++) {
        s.ingest(rec('pump', '$i', start.add(Duration(seconds: 2 * i))));
      }
      final later = DateTime.now().add(const Duration(minutes: 5));
      bool overdue() => QuietTopics.find(
        s.tree,
        now: later,
        observed: (n) =>
            s.observedSilence(n.path, n.last!.timestamp, at: later),
      ).single.isOverdue;

      expect(overdue(), isTrue, reason: 'connected: it really is silent');
      FakeTransport.created.last.drop();
      expect(s.offlineSince, isNotNull);
      expect(overdue(), isFalse);
      // Just reconnected: too early to judge.
      async.elapse(const Duration(seconds: 2));
      expect(s.isConnected, isTrue);
      expect(s.observedSilence('pump', start), lessThan(overdueLimit));
      // Not subscribed any more: can't be heard.
      s.removeSubscription('#');
      expect(overdue(), isFalse);
      s.dispose();
    });
  });

  test('an alert can report silence, once, and only while connected', () {
    fakeAsync((async) {
      final s = open(async);
      final fired = <AlertEvent>[];
      s.onAlert = fired.add;
      s.saveAlertRule(
        AlertRule(
          topicFilter: 'freezer/temp',
          condition: AlertCondition.silent,
          value: '0.001',
        ),
      );
      s.ingest(rec('freezer/temp', '-18', DateTime.now()));
      sleep(const Duration(milliseconds: 80)); // The limit is 60 ms.
      async.elapse(const Duration(seconds: 20));
      expect(fired, hasLength(1));
      expect(fired.single.describe(), contains('silent since'));

      s.ingest(rec('freezer/temp', '-18', DateTime.now()));
      async.elapse(const Duration(seconds: 5));
      sleep(const Duration(milliseconds: 80));
      async.elapse(const Duration(seconds: 5));
      expect(fired, hasLength(2), reason: 'a new silence');

      s.disconnect();
      s.connect();
      s.disconnect();
      sleep(const Duration(milliseconds: 80));
      async.elapse(const Duration(minutes: 1));
      expect(fired, hasLength(2));
      s.dispose();
    });
  });

  testWidgets('the demo opens with one tap from the welcome screen', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, fakeBroker: false);
    expect(find.byType(ConnectionsScreen), findsOneWidget);
    await tester.tap(find.text('Try the demo'));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SessionScreen), findsOneWidget);
    expect(sessions.sessions.single.isConnected, isTrue);
    await leave(tester, sessions.dispose);
  });

  testWidgets('history holds still while someone picks from it', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final s = sessions.sessions.single;
    final t0 = DateTime.now().subtract(const Duration(minutes: 1));
    var n = 0;
    void next() =>
        s.ingest(rec('t', 'v${++n}', t0.add(Duration(milliseconds: 500 * n))));
    for (var i = 0; i < 60; i++) {
      next();
    }
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) =>
                TopicDetailScreen(session: s, topic: 't', initialTab: 1),
          ),
        );
    await settle(tester);

    // The press goes to the message it began on, even if the list moves.
    final press = await tester.startGesture(tester.getCenter(find.text('v57')));
    await tester.pump(const Duration(milliseconds: 200));
    next();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 400));
    await press.up();
    await settle(tester);
    Color? colorOf(String v) => tester
        .widget<Container>(
          find
              .ancestor(of: find.text(v), matching: find.byType(Container))
              .first,
        )
        .color;
    expect(colorOf('v57'), isNotNull);
    expect(colorOf('v58'), isNull);

    // Picking holds the list.
    next();
    await settle(tester);
    expect(find.text('v62'), findsNothing);
    expect(find.textContaining('newer'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await settle(tester);
    expect(find.text('v62'), findsOneWidget);

    // So does scrolling, until it is back at the top.
    await tester.drag(find.text('v60'), const Offset(0, -300));
    await settle(tester);
    expect(find.textContaining('Paused at'), findsOneWidget);
    await tester.fling(find.byType(ListView).last, const Offset(0, 900), 3000);
    await settle(tester);
    expect(find.textContaining('Paused at'), findsNothing);
    await leave(tester, sessions.dispose);
  });

  testWidgets('host:port typed into the host field is taken apart', (
    tester,
  ) async {
    final (store, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(builder: (_) => const ProfileEditorScreen()),
        );
    await settle(tester);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Host or URL'),
      '10.0.0.5:18834',
    );
    await tester.tap(find.text('Save').first);
    await settle(tester);
    final p = store.profiles.last;
    expect((p.host, p.port), ('10.0.0.5', 18834));
    await leave(tester, sessions.dispose);
  });

  group('changed connection settings', () {
    test('are pointed out only when they matter', () {
      fakeAsync((async) {
        final s = open(async);
        s.profile = s.profile.copy()
          ..readOnly = true
          ..name = 'New name'
          ..color = 1;
        expect(s.connectionOutdated, isFalse);
        s.profile = s.profile.copy()..password = 'other';
        expect(s.connectionOutdated, isTrue);
        s.reconnectWithNewSettings();
        async.elapse(const Duration(seconds: 1));
        expect(s.isConnected, isTrue);
        expect(s.connectionOutdated, isFalse);
        s.dispose();
      });
    });
  });

  test('clearing the view keeps Sparkplug names', () {
    fakeAsync((async) {
      final s = open(async);
      Uint8List message(String? name, double v) => SparkplugCodec.encode(
        metrics: [SparkplugMetric(name: name, alias: 1, datatype: 9, value: v)],
      );
      final now = DateTime.now();
      s.ingest(rec('spBv1.0/G/NBIRTH/E', message('Motor/Speed', 1), now));
      s.clearData();
      s.ingest(rec('spBv1.0/G/NDATA/E', message(null, 60.0002), now));
      final m = s.tree.find('spBv1.0/G/NDATA/E')!.last!;
      final json = m.decoded.text!;
      // A 32-bit number without digits it never had, first in the list.
      expect(
        PayloadCodec.summary(m.decoded, m.payload),
        'Motor/Speed: 60.0002',
      );
      expect(json, contains('Motor/Speed'));
      expect(json, isNot(contains('alias')));
      s.dispose();
    });
  });

  testWidgets('a cleared topic is not called deleted', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final s = sessions.sessions.single;
    FakeTransport.created.last.deliver('a', '1', retain: true);
    await settle(tester);
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => TopicDetailScreen(session: s, topic: 'a'),
          ),
        );
    await settle(tester);
    s.clearData();
    await settle(tester);
    expect(find.textContaining('cleared in this app'), findsOneWidget);

    FakeTransport.created.last.deliver('a', '1', retain: true);
    FakeTransport.created.last.deliver('a', '', retain: true);
    await settle(tester);
    expect(find.textContaining('was deleted from the broker'), findsOneWidget);
    await leave(tester, sessions.dispose);
  });

  test('a topic with a stored message is remembered as such', () {
    fakeAsync((async) {
      final s = open(async);
      final t = FakeTransport.created.last;
      for (final topic in ['old/a', 'old/b', 'old/c']) {
        t.deliver(topic, '1', retain: true);
      }
      // Live messages come without the flag, stored or not.
      t.deliver('old/b', '2');
      t.deliver('old/d', '1');
      async.elapse(const Duration(milliseconds: 200));
      expect(s.tree.retainedCount, 3);
      expect(s.deleteRetainedSubtree(s.tree.find('old')!), 3);
      async.elapse(const Duration(milliseconds: 200));
      expect(s.tree.retainedCount, 0);
      expect(s.tree.allTopicNames, ['old/d']);
      s.dispose();
    });
  });

  test('a repeat that ends with the connection says so', () {
    fakeAsync((async) {
      final s = open(async);
      s.startRepeat((_) => request('a', 'b'), const Duration(seconds: 1));
      async.elapse(const Duration(seconds: 3));
      FakeTransport.created.last.drop();
      expect(s.notice, contains('connection was lost'));
      s.dispose();
    });
  });

  test('waits for the network when the connection worked before', () {
    fakeAsync((async) {
      FakeTransport.nextFailure = 'Network is unreachable';
      final fresh = BrokerSession(
        profile: plant(),
        transportFactory: FakeTransport.factory,
      )..connect();
      final known = BrokerSession(
        profile: plant()..lastConnected = DateTime(2026),
        transportFactory: FakeTransport.factory,
      )..connect();
      async.flushMicrotasks();
      expect(fresh.state, SessionState.disconnected);
      expect(known.state, SessionState.reconnecting);
      FakeTransport.nextFailure = null;
      async.elapse(const Duration(seconds: 5));
      expect(known.isConnected, isTrue);
      fresh.dispose();
      known.dispose();
    });
  });

  testWidgets('tiles never show a value nobody reported', (tester) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [
        plant()
          ..dashboard = [
            DashboardTile(
              type: TileType.slider,
              title: 'Brightness',
              topic: 'lamp',
              field: 'brightness',
              min: 0,
              max: 100,
            ),
            DashboardTile(
              type: TileType.toggle,
              title: 'Lamp',
              topic: 'lamp',
              field: 'state',
            ),
          ],
      ],
    );
    await tester.tap(find.text('Plant'));
    await settle(tester);
    await tester.tap(tab('Dashboard'));
    await settle(tester);
    final t = FakeTransport.created.last;
    t.deliver('lamp', '{"other": 1}');
    await settle(tester);
    expect(find.text('Unknown'), findsNWidgets(2));
    expect(find.byType(Switch), findsNothing);

    t.deliver('lamp', '{"state": "ON", "brightness": 200}');
    await settle(tester);
    expect(find.textContaining('200'), findsOneWidget);
    expect(find.textContaining('outside the slider'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    // On a wall, a long touch must not open the editor.
    final s = sessions.sessions.single;
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => KioskScreen(session: s)));
    await settle(tester);
    await tester.longPress(find.text('Lamp').last);
    await settle(tester);
    expect(find.byType(BottomSheet), findsNothing);
    await leave(tester, sessions.dispose);
  });

  testWidgets('unsent text in a topic sheet is offered again', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    final s = sessions.sessions.single;
    s.ingest(rec('t', 'old', DateTime.now()));
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(
          MaterialPageRoute<void>(
            builder: (_) => TopicDetailScreen(session: s, topic: 't'),
          ),
        );
    await settle(tester);
    await tester.tap(find.byTooltip('Publish to this topic'));
    await settle(tester);
    final payload = find.widgetWithText(TextField, 'Payload');
    await tester.enterText(payload, 'my long text');
    await tester.tapAt(const Offset(200, 20));
    await settle(tester);
    expect(payload, findsNothing);
    await tester.tap(find.byTooltip('Publish to this topic'));
    await settle(tester);
    expect(find.text('my long text'), findsOneWidget);
    await tester.tap(find.text('Use latest value'));
    await settle(tester);
    expect(find.text('my long text'), findsNothing);
    await leave(tester, sessions.dispose);
  });

  testWidgets('a search without topics leads to the payloads', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    FakeTransport.created.last.deliver('x/1', 'Kitchen climate');
    await settle(tester);
    await tester.enterText(find.byType(TextField).first, 'kitchen');
    await settle(tester);
    await tester.tap(find.text('Search payloads in Stream'));
    await settle(tester);
    expect(find.text('Kitchen climate'), findsOneWidget);
    await leave(tester, sessions.dispose);
  });

  testWidgets('a long topic keeps its end', (tester) async {
    const topic = 'factory/site-berlin/building-7/assembly/line-12/temperature';
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(child: SizedBox(width: 260, child: TopicText(topic))),
      ),
    );
    expect(tester.takeException(), isNull);
    final end = tester.getRect(find.text('/temperature'));
    expect(end.right, lessThanOrEqualTo(531));
    expect(tester.widget<Text>(find.text('/temperature')).data, '/temperature');
  });

  testWidgets('a branch says what its number counts', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [plant()]);
    await tester.tap(find.text('Plant'));
    await settle(tester);
    FakeTransport.created.last
      ..deliver('line/press/speed', '7')
      ..deliver('line/press/heat', '8')
      ..deliver('line/oven/heat', '9');
    await settle(tester);
    expect(find.text('3 topics'), findsOneWidget);
    await leave(tester, sessions.dispose);
  });

  testWidgets('publishing with MQTT 3.1.1 says where MQTT 5 is', (
    tester,
  ) async {
    for (final version in MqttVersion.values) {
      final (_, sessions, _) = await pumpApp(
        tester,
        profiles: [plant()..version = version],
      );
      await tester.tap(find.text('Plant'));
      await settle(tester);
      await tester.tap(tab('Publish'));
      await settle(tester);
      expect(
        find.textContaining('need MQTT 5', skipOffstage: false),
        version == MqttVersion.v311 ? findsOneWidget : findsNothing,
      );
      await leave(tester, sessions.dispose);
    }
  });

  test('an emptied topic is not brought back by the next start', () async {
    final dir = Directory.systemTemp.createTempSync('mqtteye');
    addTearDown(() => dir.deleteSync(recursive: true));
    final store = SnapshotStore(dir);
    final now = DateTime.now();
    await store.save('p', [rec('kept', '1', now), rec('deleted', '', now)]);
    expect((await store.load('p')).map((m) => m.topic), ['kept']);
  });

  test('lists show the measurement before the timestamp', () {
    MqttMessageRecord m(String s) => rec('a', s, DateTime.now());
    String line(MqttMessageRecord m) =>
        PayloadCodec.summary(m.decoded, m.payload);
    expect(
      line(m('{"timestamp":"2026-01-01","seq":4,"temp":21.5}')),
      startsWith('{"temp":21.5'),
    );
    expect(line(m('{"temp":21.5,"ts":1}')), '{"temp":21.5,"ts":1}');
  });
}

const overdueLimit = QuietTopics.minOverdue;
