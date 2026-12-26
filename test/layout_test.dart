// Opens every screen in the sizes people use and fails when anything
// overflows, or when a button is too small or has no name.
//
// MQTTEYE_GALLERY=<directory> also writes a picture of each.
import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/l10n/l10n.dart';
import 'package:mqtteye/models/alert_rule.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/dashboard.dart';
import 'package:mqtteye/models/responder_rule.dart';
import 'package:mqtteye/services/app_lock.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/baseline_store.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/exporter.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/recorder.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:mqtteye/ui/screens/terms_screen.dart';
import 'package:mqtteye/ui/screens/alerts_screen.dart';
import 'package:mqtteye/ui/screens/baselines_screen.dart';
import 'package:mqtteye/ui/screens/checks_screen.dart';
import 'package:mqtteye/ui/screens/compare_screen.dart';
import 'package:mqtteye/ui/screens/connections_screen.dart';
import 'package:mqtteye/ui/screens/decoders_screen.dart';
import 'package:mqtteye/ui/screens/devices_screen.dart';
import 'package:mqtteye/ui/screens/export_screen.dart';
import 'package:mqtteye/ui/screens/kiosk_screen.dart';
import 'package:mqtteye/ui/screens/map_screen.dart';
import 'package:mqtteye/ui/screens/profile_editor_screen.dart';
import 'package:mqtteye/ui/screens/quiet_topics_screen.dart';
import 'package:mqtteye/ui/screens/recordings_screen.dart';
import 'package:mqtteye/ui/screens/responders_screen.dart';
import 'package:mqtteye/ui/screens/sequences_screen.dart';
import 'package:mqtteye/ui/screens/session_screen.dart';
import 'package:mqtteye/ui/screens/settings_screen.dart';
import 'package:mqtteye/ui/screens/subscriptions_screen.dart';
import 'package:mqtteye/ui/screens/table_screen.dart';
import 'package:mqtteye/ui/screens/tools_tab.dart';
import 'package:mqtteye/ui/screens/topic_detail_screen.dart';
import 'package:mqtteye/ui/theme.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';
import 'support/sample_data.dart';

final gallery = Platform.environment['MQTTEYE_GALLERY'];

ConnectionProfile sampleProfile() => ConnectionProfile(
  name: 'Home Assistant on the server in the basement',
  host: 'homeassistant.a-rather-long-subdomain.example.com',
  production: true,
  subscriptions: [
    SubscriptionSpec(filter: '#'),
    SubscriptionSpec(filter: r'$SYS/#'),
  ],
  dashboard: [
    DashboardTile(
      type: TileType.value,
      title: 'Living room temperature',
      topic: 'home/livingroom/temperature',
      unit: '°C',
    ),
    DashboardTile(
      type: TileType.gauge,
      title: 'Kitchen humidity',
      topic: 'zigbee2mqtt/kitchen_sensor',
      field: 'humidity',
      unit: '%',
    ),
    DashboardTile(
      type: TileType.toggle,
      title: 'Living room lamp',
      topic: 'home/livingroom/lamp/state',
      field: 'state',
      commandTopic: 'home/livingroom/lamp/set',
    ),
    DashboardTile(
      type: TileType.slider,
      title: 'Brightness',
      topic: 'home/livingroom/lamp/state',
      field: 'brightness',
      commandTopic: 'home/livingroom/lamp/set',
      max: 254,
    ),
    DashboardTile(
      type: TileType.text,
      title: 'Display',
      commandTopic: 'home/display/set',
    ),
    DashboardTile(
      type: TileType.button,
      title: 'Garage door',
      commandTopic: 'home/garage/door/set',
      payload: 'TOGGLE',
    ),
    DashboardTile(
      type: TileType.chart,
      title: 'Press pressure',
      topic: 'factory/line1/press/pressure',
      unit: 'bar',
      wide: true,
    ),
  ],
  templates: [
    PublishTemplate(
      name: 'Lamp on',
      topic: 'home/livingroom/lamp/set',
      payload: '{"state": "ON"}',
    ),
  ],
  alerts: [
    AlertRule(name: 'Too warm', topicFilter: 'home/+/temperature', value: '25'),
  ],
  responders: [
    ResponderRule(
      name: 'Pretend lamp',
      when: AlertRule(topicFilter: 'home/livingroom/lamp/set'),
      replyTopic: 'home/livingroom/lamp/state',
      replyPayload: '{{payload}}',
    ),
  ],
  lastConnected: DateTime.now(),
);

typedef Build = Widget Function(BrokerSession s);

final screens = <String, Build>{
  'connections': (_) => const ConnectionsScreen(),
  'editor_new': (_) => const ProfileEditorScreen(),
  'editor': (s) => ProfileEditorScreen(profile: s.profile),
  for (final (i, n) in [
    'topics',
    'stream',
    'publish',
    'dashboard',
    'tools',
  ].indexed)
    n: (s) => SessionScreen(session: s, initialTab: i),
  'topic_json': (s) =>
      TopicDetailScreen(session: s, topic: 'zigbee2mqtt/kitchen_sensor'),
  'topic_number': (s) =>
      TopicDetailScreen(session: s, topic: 'home/livingroom/temperature'),
  'topic_sparkplug': (s) =>
      TopicDetailScreen(session: s, topic: 'spBv1.0/plant/NDATA/edge-press-01'),
  'topic_binary': (s) =>
      TopicDetailScreen(session: s, topic: 'devices/cam-2/snapshot'),
  'stats': (s) => StatsScreen(session: s),
  'quiet': (s) => QuietTopicsScreen(session: s),
  'compare': (s) => CompareScreen(
    session: s,
    initial: [
      SeriesRef(topic: 'home/livingroom/temperature'),
      SeriesRef(topic: 'zigbee2mqtt/kitchen_sensor', field: 'humidity'),
    ],
  ),
  'table': (s) => TableScreen(session: s),
  'map': (s) => MapScreen(session: s, showTiles: false),
  'alerts': (s) => AlertsScreen(session: s),
  'alert_events': (s) => AlertsScreen(session: s, initialTab: 1),
  'checks': (s) => ChecksScreen(session: s),
  'check_editor': (s) => CheckEditorScreen(session: s),
  'snapshots': (s) => BaselinesScreen(session: s),
  'sequences': (s) => SequencesScreen(session: s),
  'responders': (s) => RespondersScreen(session: s),
  'responder_editor': (s) => ResponderEditorScreen(session: s),
  'subscriptions': (s) => SubscriptionsScreen(session: s),
  'decoders': (s) => DecodersScreen(session: s),
  'decoder_editor': (s) =>
      DecoderEditorScreen(session: s, topic: 'home/energy/meter'),
  'devices': (s) => DevicesScreen(session: s),
  'kiosk': (s) => KioskScreen(session: s),
  'recordings': (_) => const RecordingsScreen(),
  'recording': (_) => RecordingDetailScreen(
    info: RecordingInfo(
      file: File('/nowhere/2026-01-01-very-long-recording-file-name.jsonl'),
      connection: 'Home Assistant on the server',
      broker: 'mqtts://homeassistant.a-rather-long-subdomain.example.com:8883',
      started: DateTime(2026, 1, 1, 12),
      messages: 48211,
      bytes: 9200000,
      ended: DateTime(2026, 1, 1, 13, 4),
    ),
  ),
  'export': (s) => ExportScreen(
    source: ExportSource.messages(s.stream, name: s.profile.name),
    formats: const [ExportFormat.json, ExportFormat.csv],
    directory: Directory.systemTemp.createTempSync('mqtteye'),
  ),
  'settings': (_) => const SettingsScreen(),
  'terms': (_) => const TermsScreen(),
};

const sizes = <String, (Size, double, Brightness)>{
  'small': (Size(320, 568), 1, Brightness.light),
  'phone': (Size(390, 844), 1, Brightness.dark),
  'large_text': (Size(390, 844), 2, Brightness.light),
  'landscape': (Size(740, 360), 1, Brightness.dark),
  // With the setting "Compact rows".
  'compact': (Size(360, 640), 1, Brightness.light),
  'tablet': (Size(1180, 820), 1, Brightness.light),
};

/// The tests have no fonts of the system to fall back to.
ThemeData withChinese(ThemeData t) =>
    t.copyWith(textTheme: t.textTheme.apply(fontFamilyFallback: ['Chinese']));

/// The other languages in the two tightest sizes.
final runs = [
  for (final size in sizes.keys) (size, 'en'),
  for (final language in appLanguages.keys)
    if (language != 'en')
      for (final size in ['small', 'large_text']) (size, language),
];

/// English texts that have a translation, to find any that slipped through.
final untranslated = {
  for (final language in ['zh', 'ms']) language: _englishOnly(language),
};

Set<String> _englishOnly(String language) {
  Map<String, dynamic> read(String l) =>
      jsonDecode(File('lib/l10n/app_$l.arb').readAsStringSync());
  final english = read('en'), other = read(language);
  final same = {
    for (final e in other.entries)
      if (e.value is String) e.value as String,
  };
  return {
    for (final e in english.entries)
      if (!e.key.startsWith('@') &&
          !(e.value as String).contains('{') &&
          !same.contains(e.value))
        e.value as String,
  };
}

void main() {
  for (final (sizeName, language) in runs) {
    final (size, scale, brightness) = sizes[sizeName]!;
    group(language == 'en' ? sizeName : '${sizeName}_$language', () {
      screens.forEach((name, build) {
        testWidgets(name, (tester) async {
          await loadFonts();
          useLanguage(Locale(language));
          addTearDown(() => useLanguage(const Locale('en')));
          tester.view.physicalSize = size * 2;
          tester.view.devicePixelRatio = 2;
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.view.reset);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

          FakeTransport.created.clear();
          FakeTransport.nextFailure = null;
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final settings = AppSettings(prefs)..compact = sizeName == 'compact';
          final store = ProfileStore(prefs, MemorySecretStore());
          final profile = sampleProfile();
          await store.save(profile);
          await store.save(
            ConnectionProfile(name: 'Bench', host: '192.168.1.20')
              ..readOnly = true,
          );
          final manager = SessionManager(
            store,
            settings,
            transportFactory: FakeTransport.factory,
            baselines: BaselineStore(Directory('/nowhere')),
          );
          final session = manager.sessionFor(profile);
          await tester.runAsync(session.connect);
          seed(session);
          session.tree.setExpandedAll(true);

          final problems = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) =>
              problems.add(d.toString().split('\n').take(12).join('\n'));
          final shot = GlobalKey();
          await tester.pumpWidget(
            RepaintBoundary(
              key: shot,
              child: MultiProvider(
                providers: [
                  ChangeNotifierProvider.value(value: settings),
                  ChangeNotifierProvider.value(value: store),
                  ChangeNotifierProvider.value(value: manager),
                  ChangeNotifierProvider(create: (_) => AppLock(settings)),
                ],
                child: MaterialApp(
                  debugShowCheckedModeBanner: false,
                  theme: withChinese(
                    brightness == Brightness.dark
                        ? AppTheme.dark()
                        : AppTheme.light(),
                  ),
                  localizationsDelegates:
                      AppLocalizations.localizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                  locale: Locale(language),
                  home: build(session),
                ),
              ),
            ),
          );
          if (name == 'export') {
            // Prepared in an isolate and files, which need real time.
            final busy = find.byType(LinearProgressIndicator);
            for (var i = 0; i < 50 && busy.evaluate().isNotEmpty; i++) {
              await tester.runAsync(
                () => Future<void>.delayed(const Duration(milliseconds: 100)),
              );
              await tester.pump(const Duration(milliseconds: 400));
            }
            expect(busy, findsNothing);
          }
          for (var i = 0; i < 4; i++) {
            await tester.pump(const Duration(milliseconds: 400));
          }
          FlutterError.onError = old;

          if (gallery != null) {
            await tester.runAsync(() async {
              final image =
                  await (shot.currentContext!.findRenderObject()!
                          as RenderRepaintBoundary)
                      .toImage(
                        pixelRatio: scale == 1 && size.width > 700 ? 1 : 1.5,
                      );
              final png = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final prefix = language == 'en'
                  ? sizeName
                  : '${sizeName}_$language';
              File('$gallery/${prefix}_$name.png')
                ..createSync(recursive: true)
                ..writeAsBytesSync(png!.buffer.asUint8List());
            });
          }
          expect(problems, isEmpty);
          if (untranslated[language] case final english?) {
            final shown = [
              for (final e in find.byType(RichText).evaluate())
                (e.widget as RichText).text.toPlainText(),
            ];
            expect(shown.where(english.contains), isEmpty);
            if (gallery != null) {
              File('$gallery/texts_$language.txt').writeAsStringSync(
                shown.map((t) => '$name|${t.replaceAll('\n', ' ')}\n').join(),
                mode: FileMode.append,
              );
            }
          }

          final semantics = tester.ensureSemantics();
          await tester.pump();
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          expect(_smallTargets(tester), isEmpty);
          semantics.dispose();

          await tester.pumpWidget(const SizedBox());
          manager.dispose();
          await tester.pump(const Duration(seconds: 1));
        });
      });
    });
  }

  testWidgets('the size check notices a small button', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        home: Center(
          child: SizedBox.square(
            dimension: 20,
            child: Semantics(
              button: true,
              label: 'tiny',
              child: GestureDetector(onTap: () {}),
            ),
          ),
        ),
      ),
    );
    expect(_smallTargets(tester).single, contains('tiny'));
    semantics.dispose();
  });
}

/// Things that react to a tap and are hard to hit. Selectable text reacts
/// too, but nothing depends on hitting it. Rows of a list may be as low as
/// 24 (WCAG 2.2 minimum); buttons and switches may not.
List<String> _smallTargets(WidgetTester tester) {
  final out = <String>[];
  void visit(SemanticsNode node) {
    final d = node.getSemanticsData();
    // Cut off by the edge of a list; scrolling brings the rest.
    final r = node.rect;
    final cut = [node.parentSemanticsClipRect, node.parentPaintClipRect]
        .nonNulls
        .any(
          (c) =>
              r.top <= c.top + 0.01 ||
              r.bottom >= c.bottom - 0.01 ||
              r.left <= c.left + 0.01 && r.width < c.width - 1 ||
              r.right >= c.right - 0.01 && r.width < c.width - 1,
        );
    if (!cut &&
        d.hasAction(SemanticsAction.tap) &&
        !d.flagsCollection.isTextField &&
        !d.flagsCollection.isHidden) {
      final control =
          d.flagsCollection.isButton ||
          d.flagsCollection.isToggled != ui.Tristate.none;
      final size = d.rect.size;
      final min = control ? 40.0 : 24.0;
      if (size.height < min || size.width < min) {
        out.add('${d.label}${d.tooltip} $size');
      }
    }
    node.visitChildren((c) {
      visit(c);
      return true;
    });
  }

  visit(
    tester.binding.renderViews.first.owner!.semanticsOwner!.rootSemanticsNode!,
  );
  return out;
}
