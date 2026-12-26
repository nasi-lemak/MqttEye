import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/app.dart';
import 'package:mqtteye/core/formatters.dart';
import 'package:mqtteye/l10n/l10n.dart';
import 'package:mqtteye/services/app_settings.dart';
import 'package:mqtteye/services/profile_store.dart';
import 'package:mqtteye/services/session_manager.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'fake_transport.dart';

Map<String, dynamic> _file(String language) =>
    jsonDecode(File('lib/l10n/app_$language.arb').readAsStringSync());

Map<String, String> _texts(String language) {
  final all = _file(language);
  return {
    for (final e in all.entries)
      if (!e.key.startsWith('@')) e.key: e.value as String,
  };
}

/// Names between braces, in plain and in plural or select form. A brace after
/// a letter opens a branch, as in `other{…}`.
Set<String> _placeholders(String text) => {
  for (final m in RegExp(
    r'\{([a-zA-Z]\w*), (?:plural|select)|(?<!\w)\{([a-zA-Z]\w*)\}',
  ).allMatches(text))
    (m[1] ?? m[2])!,
};

void main() {
  tearDown(() => useLanguage(const Locale('en')));

  test('English strings and plurals', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(l.importedCount(1), 'Imported 1 connection');
    expect(l.importedCount(3), 'Imported 3 connections');
    expect(
      l.importedCountFrom(2, 'MQTTX'),
      'Imported 2 connections from MQTTX',
    );
    expect(l.deleteConnectionTitle('Prod'), 'Delete "Prod"?');
  });

  for (final language in ['zh', 'ms']) {
    group(language, () {
      final english = _texts('en');
      final other = _texts(language);

      test('has every text, and no others', () {
        expect(other.keys.toSet(), english.keys.toSet());
        expect(other.values.where((t) => t.isEmpty), isEmpty);
      });

      test('uses only the placeholders of the English text', () {
        final file = _file('en');
        for (final e in other.entries) {
          final known =
              (file['@${e.key}'] as Map?)?['placeholders'] as Map? ?? {};
          expect(
            known.keys.toSet().containsAll(_placeholders(e.value)),
            isTrue,
            reason: '${e.key}: ${e.value}',
          );
        }
      });

      test('keeps names, addresses and codes as they are', () {
        // What a user types, or looks up in another program.
        final fixed = RegExp(
          r'\bMQTT\b|\bQoS\b|\bTLS\b|\bJSON\b|\bCSV\b|\bSAS\b|\bALPN\b|'
          r'\$SYS|\bPKCS#12\b|\bPEM\b|Sparkplug|WebSocket|Zigbee2MQTT|'
          r'Home Assistant|Tasmota|Mosquitto|HiveMQ|EMQX|AWS IoT|Azure IoT|'
          r'x-amzn-mqtt-ca|homeassistant\.local|openstreetmap\.org|MqttEye|'
          r'\b(?:1883|8883|8080|8083|8084|443)\b',
        );
        Set<String> of(String t) => {
          for (final m in fixed.allMatches(t)) m[0]!.toLowerCase(),
        };
        for (final e in other.entries) {
          expect(
            of(e.value).containsAll(of(english[e.key]!)),
            isTrue,
            reason: '${e.key}: ${english[e.key]} / ${e.value}',
          );
        }
      });
    });
  }

  test('the language follows the choice, then the system', () {
    const german = Locale('de'), malay = Locale('ms', 'MY');
    expect(resolveLanguage('zh', [malay]).languageCode, 'zh');
    expect(resolveLanguage('', [german, malay]).languageCode, 'ms');
    expect(resolveLanguage('', [german]).languageCode, 'en');
    expect(resolveLanguage('xx', []).languageCode, 'en');
    expect(
      resolveLanguage('', [
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      ]).languageCode,
      'zh',
    );
  });

  test('durations use the units of the language', () {
    const d = Duration(hours: 3, minutes: 5);
    expect(Fmt.shortDuration(d), '3h 05m');
    useLanguage(const Locale('zh'));
    expect(Fmt.shortDuration(d), '3 小时 05 分钟');
    useLanguage(const Locale('ms'));
    // "h" would read as "hari", days.
    expect(Fmt.shortDuration(d), '3 jam 05 min');
  });

  testWidgets('switching the language changes what is on screen', (t) async {
    SharedPreferences.setMockInitialValues({});
    final settings = AppSettings(await SharedPreferences.getInstance());
    final store = ProfileStore(
      await SharedPreferences.getInstance(),
      MemorySecretStore(),
    );
    final manager = SessionManager(
      store,
      settings,
      transportFactory: FakeTransport.factory,
    );
    await t.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider.value(value: store),
          ChangeNotifierProvider.value(value: manager),
        ],
        child: const MqttEyeApp(enableShortcuts: false),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Try the demo'), findsOneWidget);

    settings.language = 'ms';
    await t.pumpAndSettle();
    expect(find.text('Try the demo'), findsNothing);
    expect(find.text('Cuba demo'), findsOneWidget);

    await t.tap(find.byIcon(Icons.settings_outlined));
    await t.pumpAndSettle();
    expect(find.text('Tetapan'), findsOneWidget);
    // Changed from the open settings screen: it and those below follow.
    settings.language = 'zh';
    await t.pumpAndSettle();
    expect(find.text('设置'), findsOneWidget);
    expect(find.text('简体中文'), findsOneWidget);
    await t.tap(find.byType(BackButton));
    await t.pumpAndSettle();
    expect(find.text('试用演示'), findsOneWidget);

    // It is remembered.
    final again = AppSettings(await SharedPreferences.getInstance());
    expect(again.language, 'zh');
    await t.pumpWidget(const SizedBox());
    manager.dispose();
    await t.pump(const Duration(seconds: 1));
  });

  testWidgets('context.l10n works with and without delegates', (tester) async {
    String? text;
    Widget probe() => Builder(
      builder: (context) {
        text = context.l10n.tabTopics;
        return const SizedBox();
      },
    );
    await tester.pumpWidget(MaterialApp(home: probe()));
    expect(text, 'Topics');
    text = null;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: probe(),
      ),
    );
    await tester.pump();
    expect(text, 'Topics');
  });
}
