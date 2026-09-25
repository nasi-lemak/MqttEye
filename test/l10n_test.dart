import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/l10n/l10n.dart';

void main() {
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
