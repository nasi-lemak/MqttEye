/// Small date/number formatting helpers (kept dependency free).
class Fmt {
  Fmt._();

  static String _p2(int n) => n.toString().padLeft(2, '0');
  static String _p3(int n) => n.toString().padLeft(3, '0');

  /// `14:03:27.512`
  static String time(DateTime t, {bool millis = true}) =>
      '${_p2(t.hour)}:${_p2(t.minute)}:${_p2(t.second)}'
      '${millis ? '.${_p3(t.millisecond)}' : ''}';

  /// `2024-05-01 14:03:27.512`
  static String dateTime(DateTime t) =>
      '${t.year}-${_p2(t.month)}-${_p2(t.day)} ${time(t)}';

  /// `3s ago`, `5m ago`, `2h ago`, `4d ago`.
  static String ago(DateTime t, DateTime now) {
    final d = now.difference(t);
    if (d.inSeconds < 1) return 'now';
    if (d.inSeconds < 60) return '${d.inSeconds}s ago';
    if (d.inMinutes < 60) return '${d.inMinutes}m ago';
    if (d.inHours < 24) return '${d.inHours}h ago';
    return '${d.inDays}d ago';
  }

  /// Time between messages, precise when short: `80 ms`, `1.5 s`, `42 s`,
  /// then like [shortDuration].
  static String interval(Duration d) {
    final ms = d.inMilliseconds;
    if (ms < 1000) return '$ms ms';
    if (ms < 9950) return '${(ms / 1000).toStringAsFixed(1)} s';
    if (ms < 60000) return '${(ms / 1000).round()} s';
    return shortDuration(d);
  }

  /// `1 topic`, `12.4k topics`
  static String count(int n, String noun) =>
      '${compact(n)} $noun${n == 1 ? '' : 's'}';

  /// `45s`, `12m`, `3h 05m`, `2d 4h`
  static String shortDuration(Duration d) {
    if (d.inSeconds < 60) return '${d.inSeconds < 0 ? 0 : d.inSeconds}s';
    if (d.inMinutes < 60) return '${d.inMinutes}m';
    if (d.inHours < 24) {
      final m = d.inMinutes % 60;
      return m == 0 ? '${d.inHours}h' : '${d.inHours}h ${_p2(m)}m';
    }
    final h = d.inHours % 24;
    return h == 0 ? '${d.inDays}d' : '${d.inDays}d ${h}h';
  }

  /// `1h 04m 09s`
  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes % 60;
    final s = d.inSeconds % 60;
    if (h > 0) return '${h}h ${_p2(m)}m ${_p2(s)}s';
    if (m > 0) return '${m}m ${_p2(s)}s';
    return '${s}s';
  }

  /// `1.2k`, `3.4M`
  static String compact(num n) {
    if (n < 0) return '-${compact(-n)}';
    if (n < 1000) {
      final s = n is int ? '$n' : n.toStringAsFixed(1);
      if (double.parse(s) < 1000) return s;
    }
    // Pick the unit from the rounded value so 999999 isn't "1000k".
    final k = n / 1000;
    if (k < 10 && double.parse(k.toStringAsFixed(1)) < 10) {
      return '${k.toStringAsFixed(1)}k';
    }
    if (k < 1000 && k.round() < 1000) return '${k.toStringAsFixed(0)}k';
    return '${(n / 1000000).toStringAsFixed(1)}M';
  }

  /// Formats a chart value without trailing zeros.
  static String number(double v) {
    if (v == v.roundToDouble() && v.abs() < 1e15) return v.toInt().toString();
    final s = v.toStringAsFixed(v.abs() < 1 ? 4 : 2);
    final t = s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
    return t == '-0' ? '0' : t;
  }

  /// File-name friendly timestamp: `20240501-140327`.
  static String fileStamp(DateTime t) =>
      '${t.year}${_p2(t.month)}${_p2(t.day)}-${_p2(t.hour)}${_p2(t.minute)}${_p2(t.second)}';
}
