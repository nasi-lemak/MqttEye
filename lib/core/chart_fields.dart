import 'epoch.dart';

/// Chooses which numeric field of a payload to chart first.
class ChartFields {
  ChartFields._();

  static final _housekeeping = RegExp(
    r'(^|[._\s])(battery|linkquality|lqi|rssi|snr|signal|seq|sequence|bdseq|'
    r'timestamp|time|ts|epoch|uptime|last_?seen|heap|id|version|msg_?id|'
    r'counter|count)$',
    caseSensitive: false,
  );
  static final _measurement = RegExp(
    r'(temp|humid|press|power|energy|speed|flow|level|value|current|co2|lux|'
    r'illumin|bright|rpm|torque|vibration|position|load|rate|state)',
    caseSensitive: false,
  );

  /// The most telling key of [samples] (one map per message, oldest first).
  /// Measurements that vary win over housekeeping such as battery level,
  /// sequence numbers and timestamps.
  static String? pick(List<Map<String, double>> samples) {
    final values = <String, Set<double>>{};
    for (final s in samples) {
      s.forEach((k, v) => (values[k] ??= {}).add(v));
    }
    String? best;
    var bestScore = -1000;
    values.forEach((k, seen) {
      var score = 0;
      if (_housekeeping.hasMatch(k)) score -= 10;
      if (Epoch.tryParse(seen.first) != null) score -= 20;
      if (_measurement.hasMatch(k)) score += 5;
      if (seen.length > 1) score += 3;
      if (k.startsWith('metrics.')) score += 2;
      if (score > bestScore) {
        bestScore = score;
        best = k;
      }
    });
    return best;
  }
}
