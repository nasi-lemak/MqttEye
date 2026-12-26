import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'l10n/l10n.dart';
import 'services/app_lock.dart';
import 'services/app_settings.dart';
import 'services/baseline_store.dart';
import 'services/keep_alive.dart';
import 'services/network_watch.dart';
import 'services/profile_store.dart';
import 'services/exporter.dart';
import 'services/session_manager.dart';
import 'services/snapshot_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs);
  // Before anything produces a text, such as a restored connection's log.
  useLanguage(
    resolveLanguage(
      settings.language,
      WidgetsBinding.instance.platformDispatcher.locales,
    ),
  );
  final store = ProfileStore(prefs, const SecureSecretStore());
  await store.load();
  final support = await getApplicationSupportDirectory();
  final sessions = SessionManager(
    store,
    settings,
    snapshots: SnapshotStore(Directory('${support.path}/snapshots')),
    recordingsDir: Directory('${support.path}/recordings'),
    baselines: BaselineStore(Directory('${support.path}/baselines')),
  );
  unawaited(sessions.purgeOrphans());
  unawaited(Exporter.cleanUp());
  final background = BackgroundConnection(sessions, settings);
  NetworkWatch(sessions);
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'IBM Plex',
    ], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final appLock = AppLock(settings)..attach();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: sessions),
        ChangeNotifierProvider.value(value: appLock),
        ChangeNotifierProvider<ValueNotifier<BackgroundProblem?>>.value(
          value: background.problem,
        ),
      ],
      child: MqttEyeApp(appLock: appLock),
    ),
  );
}
