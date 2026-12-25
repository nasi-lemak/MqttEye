import '../models/mqtt_message.dart';
import 'formatters.dart';
import 'payload_codec.dart';
import 'topic_matcher.dart';
import 'topic_tree.dart';
import '../l10n/l10n.dart';

enum SysKind { text, count, rate, bytes, bytesRate, uptime }

/// One broker statistic read from `$SYS` topics.
class SysMetric {
  const SysMetric(this.label, this.kind, this.topics);
  final String label;
  final SysKind kind;

  /// Candidate topics or filters (`+` for a node name), in order.
  final List<String> topics;
}

/// A metric with its current value.
class SysValue {
  SysValue(this.metric, this.topic, this.last, this.history);
  final SysMetric metric;
  final String topic;
  final MqttMessageRecord last;

  /// Numeric history (oldest first), for trends.
  final List<double> history;

  double? get number => _parse(last.decoded.text);

  String get formatted {
    final text = last.decoded.text?.trim() ?? '';
    final n = number;
    if (n == null) return text;
    return switch (metric.kind) {
      SysKind.text => text,
      SysKind.count => Fmt.compact(n == n.roundToDouble() ? n.toInt() : n),
      SysKind.rate => '${Fmt.number(n)}/min',
      SysKind.bytes => PayloadCodec.formatBytes(n.round()),
      SysKind.bytesRate => '${PayloadCodec.formatBytes(n.round())}/min',
      SysKind.uptime => Fmt.duration(Duration(seconds: n.round())),
    };
  }

  /// Leading number of a value like `12345 seconds` or `3.2`.
  static double? _parse(String? s) {
    if (s == null) return null;
    final m = RegExp(r'^\s*(-?\d+(?:\.\d+)?)').firstMatch(s);
    return m == null ? null : double.tryParse(m.group(1)!);
  }
}

/// Reads well-known `$SYS` statistics (Mosquitto layout, plus EMQX's
/// `$SYS/brokers/<node>/...`) from the topic tree.
class BrokerSys {
  BrokerSys._();

  static List<SysMetric> get metrics => [
    SysMetric(l10n.version, SysKind.text, [
      r'$SYS/broker/version',
      r'$SYS/brokers/+/version',
    ]),
    SysMetric(l10n.uptime, SysKind.uptime, [
      r'$SYS/broker/uptime',
      r'$SYS/brokers/+/uptime',
    ]),
    SysMetric(l10n.clientsConnected, SysKind.count, [
      r'$SYS/broker/clients/connected',
      r'$SYS/broker/clients/active',
      r'$SYS/brokers/+/stats/connections/count',
    ]),
    SysMetric(l10n.clientsTotal, SysKind.count, [r'$SYS/broker/clients/total']),
    SysMetric(l10n.subscriptions, SysKind.count, [
      r'$SYS/broker/subscriptions/count',
      r'$SYS/brokers/+/stats/subscriptions/count',
    ]),
    SysMetric(l10n.retainedMessages, SysKind.count, [
      r'$SYS/broker/retained messages/count',
      r'$SYS/brokers/+/stats/retained/count',
    ]),
    SysMetric(l10n.messagesIn, SysKind.rate, [
      r'$SYS/broker/load/messages/received/1min',
    ]),
    SysMetric(l10n.messagesOut, SysKind.rate, [
      r'$SYS/broker/load/messages/sent/1min',
    ]),
    SysMetric(l10n.dataIn, SysKind.bytesRate, [
      r'$SYS/broker/load/bytes/received/1min',
    ]),
    SysMetric(l10n.dataOut, SysKind.bytesRate, [
      r'$SYS/broker/load/bytes/sent/1min',
    ]),
    SysMetric(l10n.messagesReceived, SysKind.count, [
      r'$SYS/broker/messages/received',
    ]),
    SysMetric(l10n.messagesSent, SysKind.count, [r'$SYS/broker/messages/sent']),
    SysMetric(l10n.heap, SysKind.bytes, [r'$SYS/broker/heap/current']),
  ];

  /// Metrics with a value, in [metrics] order.
  static List<SysValue> read(TopicTree tree) {
    final sys = tree.find(r'$SYS');
    if (sys == null) return const [];
    final out = <SysValue>[];
    for (final m in metrics) {
      for (final t in m.topics) {
        final node = TopicMatcher.isWildcard(t)
            ? sys
                  .descendants()
                  .where((n) => n.hasValue && TopicMatcher.matches(t, n.path))
                  .firstOrNull
            : tree.find(t);
        if (node == null || !node.hasValue) continue;
        out.add(
          SysValue(m, node.path, node.last!, [
            for (final h in node.history) ?SysValue._parse(h.decoded.text),
          ]),
        );
        break;
      }
    }
    return out;
  }
}
