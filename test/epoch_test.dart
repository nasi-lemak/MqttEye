import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/epoch.dart';
import 'package:mqtteye/ui/theme.dart';
import 'package:mqtteye/ui/widgets/payload_view.dart';

void main() {
  final t = DateTime.utc(2026, 9, 25, 10, 0, 0);
  final s = t.millisecondsSinceEpoch ~/ 1000;

  test('recognises seconds, ms, µs and ns', () {
    expect(Epoch.tryParse(s)!.toUtc(), t);
    expect(Epoch.tryParse(s * 1000)!.toUtc(), t);
    expect(Epoch.tryParse(s * 1000000)!.toUtc(), t);
    expect(Epoch.tryParse(s * 1000000000)!.toUtc(), t);
    expect(
      Epoch.tryParse(s + 0.5)!.toUtc(),
      t.add(const Duration(milliseconds: 500)),
    );
  });

  test('ignores ordinary numbers', () {
    for (final n in [0, 21.5, 1883, 65535, 123456789, -s, 99999999999]) {
      expect(Epoch.tryParse(n), isNull, reason: '$n');
    }
    expect(Epoch.tryParseText('hello'), isNull);
    expect(Epoch.tryParseText(' $s \n')!.toUtc(), t);
  });

  test('relative time in both directions', () {
    expect(Epoch.relative(t, t.add(const Duration(minutes: 5))), '5m ago');
    expect(Epoch.relative(t.add(const Duration(hours: 2)), t), 'in 2h');
  });

  test('JSON highlighter adds a date note after timestamps', () {
    const colors = JsonColors(
      key: Colors.blue,
      string: Colors.green,
      number: Colors.orange,
      literal: Colors.purple,
      punctuation: Colors.grey,
    );
    final json = '{\n  "ts": $s,\n  "temp": 21.5\n}';
    String plain(bool dates) => JsonHighlighter.highlight(
      json,
      colors,
      const TextStyle(),
      dates: dates,
    ).toPlainText();
    expect(plain(false), json);
    final withDates = plain(true);
    expect(
      withDates,
      contains('"ts": $s,  // ${Epoch.format(Epoch.tryParse(s)!)}\n'),
    );
    expect(','.allMatches(withDates).length, 1);
    expect(withDates, contains('"temp": 21.5\n'));
  });
}
