import 'formatters.dart';
import '../l10n/l10n.dart';

/// Recognises Unix timestamps in payload values.
class Epoch {
  Epoch._();

  // Plausible range: 2000-01-01 to 2100-01-01.
  static const _minSeconds = 946684800;
  static const _maxSeconds = 4102444800;

  /// The date [value] stands for when it looks like a Unix timestamp in
  /// seconds, milliseconds, microseconds or nanoseconds; null otherwise.
  static DateTime? tryParse(num value) {
    final v = value;
    if (v < 0) return null;
    for (final (scale, unitsPerMs) in const [
      (1, 0.001),
      (1000, 1.0),
      (1000000, 1000.0),
      (1000000000, 1000000.0),
    ]) {
      if (v >= _minSeconds * scale && v < _maxSeconds * scale) {
        return DateTime.fromMillisecondsSinceEpoch((v / unitsPerMs).round());
      }
    }
    return null;
  }

  /// Same as [tryParse] for text holding just a number.
  static DateTime? tryParseText(String text) {
    final t = text.trim();
    if (t.isEmpty || t.length > 22) return null;
    final n = num.tryParse(t);
    return n == null ? null : tryParse(n);
  }

  /// `5m ago` or `in 2h`.
  static String relative(DateTime t, DateTime now) {
    final d = t.difference(now);
    if (d.inSeconds.abs() < 1) return l10n.nowShort;
    final s = Fmt.shortDuration(d.abs());
    return d.isNegative ? l10n.ago(s) : l10n.inTime(s);
  }

  /// `2026-09-25 11:40:00` in local time (milliseconds when present).
  static String format(DateTime t) {
    final s = Fmt.dateTime(t);
    return s.endsWith('.000') ? s.substring(0, s.length - 4) : s;
  }
}
