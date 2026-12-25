// What the app tells about going on in the background. The system side runs
// only on a phone; docs/device-acceptance.md lists what to check there.
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/alert_notifier.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/keep_alive.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/ui/screens/alerts_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

class FakeService extends BackgroundService {
  FakeService();
  final log = <String>[];
  bool allowed = true;
  late void Function() end;

  @override
  void listen(void Function() onEnded) => end = onEnded;
  @override
  Future<bool> start(String text) async {
    log.add('start $text');
    return running = allowed;
  }

  @override
  Future<void> update(String text) async => log.add('update $text');
  @override
  Future<void> stop() async {
    running = false;
    log.add('stop');
  }

  bool running = false;
  @override
  Future<bool> isRunning() async => running;
}

class FakeNotifications extends SystemNotifications {
  FakeNotifications([this.isAllowed]);
  final bool? isAllowed;
  final shown = <String>[];

  @override
  Future<bool?> allowed() async => isAllowed;
  @override
  Future<void> show({required String title, required String body}) async =>
      shown.add(title);
}

void main() {
  late AppSettings settings;
  late SessionManager sessions;
  late FakeService service;
  late FakeNotifications notifications;
  late BackgroundConnection background;

  Future<void> setUpWith(WidgetTester tester) async {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
    SharedPreferences.setMockInitialValues({'backgroundConnection': true});
    final prefs = await SharedPreferences.getInstance();
    settings = AppSettings(prefs);
    sessions = SessionManager(
      ProfileStore(prefs, MemorySecretStore()),
      settings,
      transportFactory: FakeTransport.factory,
    );
    background = BackgroundConnection(
      sessions,
      settings,
      service: service = FakeService(),
      notifications: notifications = FakeNotifications(),
      supported: true,
    );
    addTearDown(background.dispose);
  }

  testWidgets('the notice never says connected while it is not', (t) async {
    await setUpWith(t);
    final s = sessions.sessionFor(ConnectionProfile(name: 'Plant', host: 'p'));
    s.connect();
    await t.pump(const Duration(seconds: 1));
    expect(service.log.last, endsWith('Connected to Plant'));
    FakeTransport.nextFailure = 'gone';
    FakeTransport.created.last.drop();
    await t.pump(const Duration(milliseconds: 100));
    expect(service.log.last, 'update Reconnecting to Plant');
    s.disconnect();
    await t.pump(const Duration(milliseconds: 100));
    expect(service.log.last, 'stop');
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('when Android ends it the user is told, and it starts again '
      'when the app is opened', (t) async {
    await setUpWith(t);
    sessions.sessionFor(ConnectionProfile(name: 'Plant', host: 'p')).connect();
    await t.pump(const Duration(seconds: 1));
    service.log.clear();
    service.end();
    expect(notifications.shown, ['Background connection ended']);
    // Not from the background, where Android would refuse.
    settings.highlightUpdates = false;
    await t.pump(const Duration(seconds: 1));
    expect(service.log, isEmpty);
    background.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await t.pump(const Duration(milliseconds: 100));
    expect(service.log, ['start Connected to Plant']);
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('if it ended without a word, it starts when the app is opened', (
    t,
  ) async {
    await setUpWith(t);
    sessions.sessionFor(ConnectionProfile(name: 'Plant', host: 'p')).connect();
    await t.pump(const Duration(seconds: 1));
    service.log.clear();
    background.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await t.pump(const Duration(milliseconds: 100));
    expect(service.log, isEmpty);
    service.running = false;
    background.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await t.pump(const Duration(milliseconds: 100));
    expect(service.log, ['start Connected to Plant']);
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('losing the connection is reported when alerts depend on it', (
    t,
  ) async {
    await setUpWith(t);
    final shown = FakeNotifications();
    var discreet = false;
    final notifier = AlertNotifier(
      sessions,
      messengerKey: GlobalKey(),
      system: shown,
      discreet: () => discreet,
    );
    addTearDown(notifier.dispose);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    addTearDown(
      () => t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed),
    );
    final s = sessions.sessionFor(
      ConnectionProfile(
        name: 'Plant',
        host: 'p',
        alerts: [
          AlertRule(
            topicFilter: 'pump',
            condition: AlertCondition.any,
            notify: true,
          ),
        ],
      ),
    );
    s.connect();
    await t.pump(const Duration(seconds: 1));

    // Back within two minutes: nothing to report.
    FakeTransport.created.last.drop();
    await t.pump(const Duration(minutes: 3));
    expect(shown.shown, isEmpty);

    FakeTransport.nextFailure = 'gone';
    FakeTransport.created.last.drop();
    await t.pump(const Duration(minutes: 3));
    expect(shown.shown, ['Connection lost']);
    await t.pump(const Duration(minutes: 30));
    expect(shown.shown, hasLength(1));

    // With the app lock on, an alert doesn't say what happened.
    FakeTransport.nextFailure = null;
    shown.shown.clear();
    await s.reconnectNow();
    await t.pump(const Duration(seconds: 1));
    FakeTransport.created.last.deliver('pump', '1');
    await t.pump(const Duration(seconds: 1));
    discreet = true;
    await t.pump(const Duration(minutes: 2));
    s.ingest(
      MqttMessageRecord(
        id: 9,
        topic: 'pump',
        payload: Uint8List.fromList([50]),
        qos: 0,
        retain: false,
        timestamp: DateTime.now().add(const Duration(hours: 1)),
      ),
    );
    await t.pump(const Duration(seconds: 1));
    expect(shown.shown, [contains('Plant'), 'MqttEye']);
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('a refused start is not taken for a running one', (t) async {
    await setUpWith(t);
    service.allowed = false;
    sessions.sessionFor(ConnectionProfile(name: 'Plant', host: 'p')).connect();
    await t.pump(const Duration(seconds: 1));
    expect(background.problem.value, BackgroundProblem.notAllowed);
    expect(service.log, hasLength(1));
    sessions.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('the alert screen says when alerts will not reach you', (
    t,
  ) async {
    await setUpWith(t);
    Future<void> show(TargetPlatform platform, {bool? allowed}) => t.pumpWidget(
      MultiProvider(
        key: UniqueKey(),
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider<ValueNotifier<BackgroundProblem?>>.value(
            value: background.problem,
          ),
        ],
        child: MaterialApp(
          theme: ThemeData(platform: platform),
          home: Scaffold(
            body: AlertReach(notifications: FakeNotifications(allowed)),
          ),
        ),
      ),
    );

    await show(TargetPlatform.iOS);
    expect(find.textContaining('iOS pauses apps'), findsOneWidget);

    settings.backgroundConnection = false;
    await show(TargetPlatform.android);
    expect(find.textContaining('only fire while'), findsOneWidget);
    await t.tap(find.text('Stay connected'));
    await t.pumpAndSettle();
    expect(settings.backgroundConnection, isTrue);
    expect(find.textContaining('only fire while'), findsNothing);

    await show(TargetPlatform.android, allowed: false);
    await t.pumpAndSettle();
    expect(find.textContaining('Notifications are off'), findsOneWidget);
    sessions.dispose();
  });
}
