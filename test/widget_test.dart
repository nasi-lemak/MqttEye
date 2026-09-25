import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

Future<(ProfileStore, SessionManager)> pumpApp(
  WidgetTester tester, {
  List<ConnectionProfile> profiles = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs);
  final store = ProfileStore(prefs, MemorySecretStore());
  for (final p in profiles) {
    await store.save(p);
  }
  final sessions = SessionManager(
    store,
    settings,
    transportFactory: FakeTransport.factory,
  );
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: sessions),
      ],
      child: const MqttEyeApp(enableShortcuts: false),
    ),
  );
  await tester.pumpAndSettle();
  return (store, sessions);
}

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  testWidgets('shows welcome screen and adds a public broker', (tester) async {
    final (store, _) = await pumpApp(tester);
    expect(find.text('Explore your MQTT broker'), findsOneWidget);
    await tester.tap(find.text('HiveMQ public broker'));
    await tester.pumpAndSettle();
    expect(store.profiles.single.host, 'broker.hivemq.com');
    expect(find.text('broker.hivemq.com'), findsNothing); // uri shown instead
    expect(find.text('mqtt://broker.hivemq.com:1883'), findsOneWidget);
  });

  testWidgets('connects, builds the topic tree and opens details', (
    tester,
  ) async {
    final profile = ConnectionProfile(name: 'Local', host: 'localhost');
    final (_, sessions) = await pumpApp(tester, profiles: [profile]);

    await tester.tap(find.text('Local'));
    await tester.pumpAndSettle();
    expect(find.text('Waiting for messages…'), findsOneWidget);

    final t = FakeTransport.created.single;
    t.deliver('home/kitchen/temperature', '21.5', retain: true);
    t.deliver('home/kitchen/temperature', '22.0');
    t.deliver('home/door', '{"open": false}');
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.chevron_right).first);
    await tester.pumpAndSettle();
    expect(find.text('kitchen'), findsOneWidget);
    expect(find.text('door'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_right).at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('temperature'));
    await tester.pumpAndSettle();

    // Topic details: value, history, chart.
    expect(find.text('home/kitchen/temperature'), findsWidgets);
    expect(find.textContaining('22.0'), findsWidgets);
    await tester.tap(find.text('Chart'));
    await tester.pumpAndSettle();
    expect(find.text('Last'), findsOneWidget);
    await tester.tap(find.text('Diff'));
    await tester.pumpAndSettle();
    expect(find.textContaining('+1'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    // Stream tab lists all three messages.
    await tester.tap(find.text('Stream'));
    await tester.pumpAndSettle();
    expect(find.text('home/kitchen/temperature'), findsNWidgets(2));
    expect(find.text('home/door'), findsOneWidget);

    // Stats tab.
    await tester.tap(find.text('Stats'));
    await tester.pump();
    expect(find.text('Received'), findsWidgets);

    await sessions.close(profile.id);
    await tester.pumpAndSettle();
  });

  testWidgets('publishes from the publish tab', (tester) async {
    final profile = ConnectionProfile(name: 'Local', host: 'localhost');
    await pumpApp(tester, profiles: [profile]);
    await tester.tap(find.text('Local'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Publish').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'lamp/set');
    await tester.enterText(
      find.widgetWithText(TextField, 'Payload'),
      'ON {{counter}}',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Publish'));
    await tester.pump(const Duration(milliseconds: 200));

    final t = FakeTransport.created.single;
    expect(t.publishedRequests.single.topic, 'lamp/set');
    expect(String.fromCharCodes(t.publishedRequests.single.payload), 'ON 0');
    await tester.pumpAndSettle();
    expect(find.textContaining('Published'), findsWidgets);
  });

  testWidgets('shares a connection as QR code', (tester) async {
    final profile = ConnectionProfile(name: 'Plant', host: 'mqtt.plant');
    await pumpApp(tester, profiles: [profile]);
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share as QR code'));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.textContaining('Passwords and private keys'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
  });

  testWidgets('settings expose connection options', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Remember last values'), findsOneWidget);
    expect(find.text('Keep screen on'), findsOneWidget);
    await tester.tap(find.text('Keep screen on'));
    await tester.pumpAndSettle();
  });
}
