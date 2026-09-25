import 'dart:math';

/// `{{...}}` placeholders in payloads, so repeated sends can vary:
/// `timestamp` (ms), `unix` (s), `iso`, `counter`, `random` (0–1),
/// `randomInt` (0–99) and `uuid`.
class Placeholders {
  Placeholders._();

  static final _pattern = RegExp(r'\{\{\s*(\w+)\s*\}\}');
  static final _rand = Random();

  static String expand(String input, {int counter = 0, DateTime? now}) {
    if (!input.contains('{{')) return input;
    final t = now ?? DateTime.now();
    final r = _rand;
    return input.replaceAllMapped(_pattern, (m) {
      switch (m.group(1)) {
        case 'timestamp':
          return '${t.millisecondsSinceEpoch}';
        case 'unix':
          return '${t.millisecondsSinceEpoch ~/ 1000}';
        case 'iso':
          return t.toIso8601String();
        case 'counter':
          return '$counter';
        case 'random':
          return r.nextDouble().toStringAsFixed(4);
        case 'randomInt':
          return '${r.nextInt(100)}';
        case 'uuid':
          String hex(int n) =>
              List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
          return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
        default:
          return m.group(0)!;
      }
    });
  }
}
