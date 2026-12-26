import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/baseline_store.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/diagnostics.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/services/snapshot_store.dart';
import 'package:mqtteye/ui/screens/map_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';
import 'support/sample_data.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mqtteye_privacy'));
  tearDown(() => dir.deleteSync(recursive: true));

  List<String> files() => [
    for (final f in dir.listSync(recursive: true))
      if (f is File) f.path.substring(dir.path.length + 1),
  ];

  Future<(ProfileStore, SessionManager, AppSettings)> manager(
    List<ConnectionProfile> profiles,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = AppSettings(prefs);
    final store = ProfileStore(prefs, MemorySecretStore());
    await store.load();
    for (final p in profiles) {
      await store.save(p);
    }
    final m = SessionManager(
      store,
      settings,
      transportFactory: FakeTransport.factory,
      snapshots: SnapshotStore(Directory('${dir.path}/values')),
      baselines: BaselineStore(Directory('${dir.path}/snapshots')),
      recordingsDir: Directory('${dir.path}/recordings'),
    );
    addTearDown(m.dispose);
    return (store, m, settings);
  }

  Future<void> receive(SessionManager m, ConnectionProfile p) async {
    final s = m.sessionFor(p);
    s.ingest(rec('secret/${p.name}', 'value', DateTime.now()));
    await m.saveAll();
  }

  test('deleting a connection deletes what was saved about it', () async {
    final a = ConnectionProfile(name: 'a', host: 'a');
    final b = ConnectionProfile(name: 'b', host: 'b');
    final (_, m, _) = await manager([a, b]);
    await receive(m, a);
    await receive(m, b);
    expect(files().where((f) => f.contains(a.id)), isNotEmpty);
    await m.forget(a.id);
    expect(files().where((f) => f.contains(a.id)), isEmpty);
    expect(files().where((f) => f.contains(b.id)), isNotEmpty);
  });

  test('data of connections deleted by an older version is removed', () async {
    final a = ConnectionProfile(name: 'a', host: 'a');
    final (_, m, _) = await manager([a]);
    await receive(m, a);
    final left = File(
      '${dir.path}/values/${files().first.split('/').last}'.replaceAll(
        a.id,
        'gone',
      ),
    );
    left.writeAsStringSync('x');
    await m.purgeOrphans();
    expect(left.existsSync(), isFalse);
    expect(files().where((f) => f.contains(a.id)), isNotEmpty);
  });

  test('sizes are shown and each kind can be deleted', () async {
    final a = ConnectionProfile(name: 'a', host: 'a');
    final (_, m, _) = await manager([a]);
    expect(await m.storageUse(), (values: 0, snapshots: 0, recordings: 0));
    await receive(m, a);
    Directory('${dir.path}/recordings').createSync();
    File('${dir.path}/recordings/old.jsonl').writeAsStringSync('12345');
    var use = await m.storageUse();
    expect(use.values, greaterThan(0));
    expect(use.recordings, 5);
    await m.deleteAllRecordings();
    use = await m.storageUse();
    expect(use.recordings, 0);
    expect(use.values, greaterThan(0));
    await m.deleteSavedValues();
    expect((await m.storageUse()).values, 0);
  });

  test('turning off remembered values deletes them', () async {
    final a = ConnectionProfile(name: 'a', host: 'a');
    final (_, m, settings) = await manager([a]);
    await receive(m, a);
    settings.rememberValues = false;
    for (var i = 0; i < 50 && (await m.storageUse()).values > 0; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect((await m.storageUse()).values, 0);
  });

  test('a copied connection report hides names and addresses', () {
    final p = ConnectionProfile(
      host: 'plant7.acme.example',
      username: 'operator',
      password: 'hunter22',
      clientId: 'ops-phone-3',
    );
    final d = ConnectionDiagnostics(p);
    d.dns.details.add(
      'plant7.acme.example → 10.20.30.40, fe80::1:2 at 10:20:30',
    );
    d.tls.details.add('Subject: /CN=plant7.acme.example/O=Acme');
    d.mqtt.details.add('Connected as operator with ops-phone-3');
    final text = d.report();
    for (final secret in [
      'plant7',
      'acme',
      'Acme',
      'operator',
      'hunter22',
      'ops-phone-3',
      '10.20.30.40',
      'fe80',
    ]) {
      expect(text, isNot(contains(secret)));
    }
    expect(text, contains('at 10:20:30'));
    // Asked for explicitly: with addresses, still never the password.
    final full = d.report(includeAddress: true);
    expect(full, contains('plant7.acme.example'));
    expect(full, isNot(contains('hunter22')));
  });

  testWidgets('the map loads nothing until the user agrees', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    final s = BrokerSession(profile: ConnectionProfile(host: 'h'));
    s.ingest(rec('car/gps', '{"lat": 52.1, "lon": 4.2}', DateTime.now()));
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: settings,
        child: MaterialApp(home: MapScreen(session: s)),
      ),
    );
    await tester.pump();
    expect(find.byType(TileLayer), findsNothing);
    expect(find.textContaining('openstreetmap.org'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    s.dispose();
  });

  test('hiding content reaches Android', () async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    final calls = <Object?>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mqtteye/privacy'), (
          c,
        ) async {
          calls.add(c.arguments);
          return null;
        });
    settings.hideContent = true;
    settings.hideContent = false;
    await Future<void>.delayed(Duration.zero);
    expect(calls, [true, false]);
  });
}
