// Journeys through a connection's workspace: what the user typed, chose or
// filtered is still there after going somewhere else.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/demo_transport.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/ui/screens/profile_editor_screen.dart';
import 'package:mqtteye/ui/screens/responders_screen.dart';
import 'package:mqtteye/ui/screens/session_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';
import 'support/sample_data.dart';

class BrokenSecretStore extends MemorySecretStore {
  @override
  Future<void> write(String key, String value) async =>
      throw Exception('keystore locked');
}

Future<(ProfileStore, SessionManager, AppSettings)> pumpApp(
  WidgetTester tester, {
  List<ConnectionProfile> profiles = const [],
  SecretStore? secrets,
  bool fakeBroker = true,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs);
  final store = ProfileStore(prefs, secrets ?? MemorySecretStore());
  for (final p in profiles) {
    await store.save(p);
  }
  final sessions = SessionManager(
    store,
    settings,
    transportFactory: fakeBroker ? FakeTransport.factory : null,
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
  return (store, sessions, settings);
}

Finder tab(String label) =>
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label));

Future<void> settle(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    FakeTransport.created.clear();
    FakeTransport.nextFailure = null;
  });

  ConnectionProfile profile(String name) =>
      ConnectionProfile(name: name, host: '$name.local'.toLowerCase());

  testWidgets('draft, filter and tab survive leaving the workspace', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [profile('Home')]);
    await tester.tap(find.text('Home'));
    await settle(tester);
    final s = sessions.sessions.single;
    s.ingest(rec('home/lamp', 'on', DateTime.now()));
    s.ingest(rec('plant/pump', 'off', DateTime.now()));
    await settle(tester);

    await tester.enterText(find.byType(TextField).first, 'pump');
    await settle(tester);
    expect(find.textContaining('lamp'), findsNothing);

    await tester.tap(tab('Publish'));
    await settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Topic'), 'a/draft');
    await tester.enterText(find.widgetWithText(TextField, 'Payload'), 'half…');
    await settle(tester);

    // To another tab and back, then out of the workspace and back in.
    await tester.tap(tab('Stream'));
    await settle(tester);
    await tester.tap(tab('Publish'));
    await settle(tester);
    expect(find.text('half…'), findsOneWidget);
    Navigator.of(tester.element(find.byType(SessionScreen))).pop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Home'));
    await settle(tester);
    expect(find.text('a/draft'), findsOneWidget);
    expect(find.text('half…'), findsOneWidget);

    await tester.tap(tab('Topics'));
    await settle(tester);
    expect(find.text('pump'), findsWidgets);
    expect(find.textContaining('lamp'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('switching brokers keeps both drafts apart', (tester) async {
    final (_, sessions, _) = await pumpApp(
      tester,
      profiles: [profile('Home'), profile('Factory')],
    );
    for (final name in ['Factory', 'Home']) {
      await tester.tap(find.text(name));
      await settle(tester);
      await tester.tap(tab('Publish'));
      await settle(tester);
      await tester.enterText(
        find.widgetWithText(TextField, 'Topic'),
        'draft/$name',
      );
      await settle(tester);
      Navigator.of(tester.element(find.byType(SessionScreen))).pop();
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Factory'));
    await settle(tester);
    expect(find.text('draft/Factory'), findsOneWidget);
    expect(find.text('draft/Home'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('leaving an edited connection asks first', (tester) async {
    final (store, sessions, _) = await pumpApp(tester);
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    nav.push(
      MaterialPageRoute<void>(builder: (_) => const ProfileEditorScreen()),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'broker.example');
    await tester.pumpAndSettle();
    await nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.byType(ProfileEditorScreen), findsOneWidget);
    expect(store.profiles, isEmpty);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('so do the smaller editors, but only after an edit', (
    tester,
  ) async {
    final (_, sessions, _) = await pumpApp(tester, profiles: [profile('Home')]);
    final s = sessions.sessionFor(profile('Home'));
    final nav = Navigator.of(tester.element(find.byType(Scaffold).first));
    Future<void> open() async {
      nav.push(
        MaterialPageRoute<void>(
          builder: (_) => ResponderEditorScreen(session: s),
        ),
      );
      await tester.pumpAndSettle();
    }

    await open();
    await nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.byType(ResponderEditorScreen), findsNothing);

    await open();
    await tester.enterText(find.byType(TextFormField).first, 'Echo');
    await tester.pumpAndSettle();
    await nav.maybePop();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Echo'), findsOneWidget);
    await nav.maybePop();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Discard'));
    await tester.pumpAndSettle();
    expect(find.byType(ResponderEditorScreen), findsNothing);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('a password the device refuses to store is not lost silently', (
    tester,
  ) async {
    final (store, sessions, _) = await pumpApp(
      tester,
      secrets: BrokenSecretStore(),
    );
    expect(await store.save(profile('Home')..password = 'hunter22'), isFalse);
    expect(await store.save(profile('Open')), isTrue);
    await tester.pumpWidget(const SizedBox());
    sessions.dispose();
  });

  testWidgets('the demo works without any network', (tester) async {
    final (_, sessions, _) = await pumpApp(tester, fakeBroker: false);
    await tester.tap(find.textContaining('demo').first);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    final s = sessions.sessions.single;
    await tester.pump(const Duration(seconds: 12));
    expect(s.profile.isDemo, isTrue);
    expect(s.isConnected, isTrue);
    expect(s.tree.topicCount, greaterThan(8));
    expect(find.textContaining('Demo'), findsWidgets);
    await tester.pumpWidget(const SizedBox());
    await sessions.close(s.profile.id);
    sessions.dispose();
  });

  test('the demo behaves like a broker', () async {
    final p = ConnectionProfile(host: 'demo');
    final t = DemoTransport(p);
    final got = <String>[];
    final retained = <String>[];
    t.messages.listen((m) => (m.retain ? retained : got).add(m.topic));
    await t.connect('x');
    t.subscribe(SubscriptionSpec(filter: 'home/#'));
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(retained, isNotEmpty);
    expect(retained.every((x) => x.startsWith('home/')), isTrue);
    t.dispose();
  });
}
