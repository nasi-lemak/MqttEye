// Measures the real app under load. Not part of the shipped app.
//
//   flutter build linux --release -t tool/load/main_load.dart
//   LOAD_PORT=1883 LOAD_TAB=topics <bundle>/mqtteye
//
// Connects to a broker, opens the workspace and prints one line per second:
// messages received, topics, frames drawn, frame times, the longest time the
// UI thread was busy without a break, and memory.
import 'dart:async';
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/ui/screens/session_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // ignore: invalid_use_of_visible_for_testing_member, no real settings
  SharedPreferences.setMockInitialValues({});
  final env = Platform.environment;
  final prefs = await SharedPreferences.getInstance();
  final settings = AppSettings(prefs);
  final store = ProfileStore(prefs, MemorySecretStore());
  final sessions = SessionManager(store, settings);
  final ports = (env['LOAD_PORT'] ?? '1883').split(',').map(int.parse);
  final profiles = [
    for (final port in ports)
      ConnectionProfile(
        name: 'Load $port',
        host: env['LOAD_HOST'] ?? '127.0.0.1',
        port: port,
        version: env['LOAD_V5'] == '1' ? MqttVersion.v5 : MqttVersion.v311,
      ),
  ];
  for (final p in profiles) {
    await store.save(p);
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: settings),
        ChangeNotifierProvider.value(value: store),
        ChangeNotifierProvider.value(value: sessions),
      ],
      child: const MqttEyeApp(enableShortcuts: false),
    ),
  );

  final frames = <FrameTiming>[];
  WidgetsBinding.instance.addTimingsCallback(frames.addAll);
  await Future<void>.delayed(const Duration(milliseconds: 500));
  for (final p in profiles) {
    unawaited(sessions.sessionFor(p).connect());
  }
  final s = sessions.sessionFor(profiles.first);
  Element? context;
  void visit(Element e) {
    if (e.widget is Scaffold) context ??= e;
    e.visitChildren(visit);
  }

  WidgetsBinding.instance.rootElement!.visitChildren(visit);
  openWorkspace(
    context!,
    s,
    tab: switch (env['LOAD_TAB']) {
      'stream' => WorkspaceTab.stream,
      'dashboard' => WorkspaceTab.dashboard,
      _ => WorkspaceTab.topics,
    },
  );
  if (env['LOAD_EXPAND'] == '1') {
    Timer.periodic(
      const Duration(seconds: 1),
      (_) => s.tree.setExpandedAll(true),
    );
  }

  var worst = 0;
  final beat = Stopwatch()..start();
  Timer.periodic(const Duration(milliseconds: 5), (_) {
    final gap = beat.elapsedMilliseconds - 5;
    beat.reset();
    if (gap > worst) worst = gap;
  });
  var before = 0;
  Timer.periodic(const Duration(seconds: 1), (_) {
    final total = sessions.sessions.fold(0, (n, x) => n + x.stats.messagesIn);
    final ms = [for (final f in frames) f.totalSpan.inMicroseconds / 1000]
      ..sort();
    final build = [for (final f in frames) f.buildDuration.inMicroseconds]
      ..sort();
    stdout.writeln(
      'LOAD in/s=${total - before} total=$total '
      'topics=${s.tree.topicCount} frames=${ms.length} '
      'build_p50=${build.isEmpty ? 0 : (build[build.length ~/ 2] / 1000).toStringAsFixed(1)} '
      'frame_p95=${ms.isEmpty ? 0 : ms[(ms.length * .95).floor()].toStringAsFixed(1)} '
      'stall=$worst rss=${ProcessInfo.currentRss ~/ 1048576} '
      'history=${s.tree.historyCost ~/ 1048576} state=${s.state.name}',
    );
    before = total;
    worst = 0;
    frames.clear();
  });
}
