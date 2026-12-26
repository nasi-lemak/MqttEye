import 'dart:math';

import '../l10n/l10n.dart';

/// Remembers generator state between sends (random walks), so values
/// evolve smoothly. Keep one per repeating publisher or sequence run.
class PlaceholderState {
  final Map<String, double> _walks = {};
}

/// `{{...}}` placeholders in payloads, so repeated sends can vary:
///
/// - `timestamp` (ms), `unix` (s), `iso`, `counter`, `uuid`
/// - `random` (0–1) or `random:min:max`, `randomInt` (0–99) or
///   `randomInt:min:max`
/// - simulated sensor data: `sine:period:min:max` (period in seconds),
///   `ramp:period:min:max` (sawtooth), `walk:start:step:min:max` (random
///   walk; needs a [PlaceholderState] to continue between sends),
///   `choice:a|b|c` and `bool` or `bool:probability`
class Placeholders {
  Placeholders._();

  static final _pattern = RegExp(r'\{\{\s*(\w+)(?::([^}]*))?\s*\}\}');
  static final _rand = Random();

  /// Help text listing what is supported.
  static String get help => l10n.placeholders(
    '{{counter}} {{timestamp}} {{iso}} {{uuid}} {{random:0:10}} {{randomInt:1:6}} {{sine:60:18:25}} {{ramp:30:0:100}} {{walk:50:1:0:100}} {{choice:on|off}} {{bool}}',
  );

  static String expand(
    String input, {
    int counter = 0,
    DateTime? now,
    PlaceholderState? state,
    Random? random,
  }) {
    if (!input.contains('{{')) return input;
    final t = now ?? DateTime.now();
    final r = random ?? _rand;
    return input.replaceAllMapped(_pattern, (m) {
      final args = m.group(2)?.split(':') ?? const <String>[];
      double arg(int i, double fallback) => i < args.length
          ? double.tryParse(args[i].trim()) ?? fallback
          : fallback;
      final seconds = t.millisecondsSinceEpoch / 1000;
      switch (m.group(1)) {
        case 'timestamp':
          return '${t.millisecondsSinceEpoch}';
        case 'unix':
          return '${t.millisecondsSinceEpoch ~/ 1000}';
        case 'iso':
          return t.toUtc().toIso8601String();
        case 'counter':
          return '$counter';
        case 'random':
          if (args.isEmpty) return r.nextDouble().toStringAsFixed(4);
          final lo = arg(0, 0), hi = arg(1, 1);
          return _fmt(lo + r.nextDouble() * (hi - lo));
        case 'randomInt':
          if (args.isEmpty) return '${r.nextInt(100)}';
          final lo = arg(0, 0).round(), hi = arg(1, 99).round();
          return hi <= lo ? '$lo' : '${lo + r.nextInt(hi - lo + 1)}';
        case 'sine':
          final period = arg(0, 60), lo = arg(1, 0), hi = arg(2, 100);
          final phase = period <= 0 ? 0.0 : 2 * pi * seconds / period;
          return _fmt(lo + (hi - lo) * (sin(phase) + 1) / 2);
        case 'ramp':
          final period = arg(0, 60), lo = arg(1, 0), hi = arg(2, 100);
          final f = period <= 0 ? 0.0 : (seconds % period) / period;
          return _fmt(lo + (hi - lo) * f);
        case 'walk':
          final start = arg(0, 50), step = arg(1, 1);
          final lo = arg(2, double.negativeInfinity);
          final hi = arg(3, double.infinity);
          final key = m.group(0)!;
          final prev = state?._walks[key];
          var v = prev == null ? start : prev + (r.nextDouble() * 2 - 1) * step;
          if (v < lo) v = lo;
          if (v > hi) v = hi;
          state?._walks[key] = v;
          return _fmt(v);
        case 'choice':
          final options = (m.group(2) ?? '').split('|');
          return options[r.nextInt(options.length)];
        case 'bool':
          return r.nextDouble() < arg(0, 0.5) ? 'true' : 'false';
        case 'uuid':
          String hex(int n) =>
              List.generate(n, (_) => r.nextInt(16).toRadixString(16)).join();
          return '${hex(8)}-${hex(4)}-4${hex(3)}-${(8 + r.nextInt(4)).toRadixString(16)}${hex(3)}-${hex(12)}';
        default:
          return m.group(0)!;
      }
    });
  }

  /// Up to two decimals, without trailing zeros.
  static String _fmt(double v) {
    final s = v.toStringAsFixed(2);
    final t = s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
    return t == '-0' ? '0' : t;
  }
}
