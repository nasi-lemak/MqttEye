import 'topic_tree.dart';

/// A topic and how long it has been silent.
class QuietTopic {
  QuietTopic(this.node, this.silentFor, this.usualInterval, {this.observed});

  final TopicNode node;
  final Duration silentFor;

  /// The part of [silentFor] in which a message could have reached this app.
  /// While it was not connected, silence says nothing about the device.
  final Duration? observed;

  /// Typical time between messages (median gap), when there is enough
  /// history to tell.
  final Duration? usualInterval;

  /// True when the value only comes from the previous app session.
  bool get notSeenThisSession => node.last?.restored ?? false;

  /// Published once and retained, e.g. configuration or device info.
  bool get isStatic => usualInterval == null && (node.last?.retain ?? false);

  /// Silent for much longer than usual: probably offline or stuck.
  bool get isOverdue {
    final usual = usualInterval;
    if (usual == null) return false;
    final limit = usual * QuietTopics.overdueFactor;
    return (observed ?? silentFor) >
        (limit < QuietTopics.minOverdue ? QuietTopics.minOverdue : limit);
  }
}

/// Finds topics that stopped sending: the "which sensor died?" view.
class QuietTopics {
  QuietTopics._();

  /// A topic is overdue after this many usual intervals...
  static const overdueFactor = 3;

  /// ...and never sooner than this.
  static const minOverdue = Duration(seconds: 30);

  /// Topics sorted by how long they have been silent, longest first.
  /// See [QuietTopic.observed].
  static List<QuietTopic> find(
    TopicTree tree, {
    DateTime? now,
    Duration Function(TopicNode node)? observed,
  }) {
    final t = now ?? DateTime.now();
    final out = <QuietTopic>[];
    for (final n in tree.allTopics) {
      final last = n.last;
      if (last == null || last.outgoing) continue;
      out.add(
        QuietTopic(
          n,
          t.difference(last.timestamp),
          usualInterval(n),
          observed: observed?.call(n),
        ),
      );
    }
    out.sort((a, b) => b.silentFor.compareTo(a.silentFor));
    return out;
  }

  /// Median gap between live messages on [n], or null with fewer than
  /// three of them. Retained deliveries don't count: they arrive when
  /// subscribing, not when they were published.
  ///
  /// [recent] limits this to the newest messages.
  static Duration? usualInterval(TopicNode n, {int? recent}) {
    final skip = recent == null || n.history.length <= recent
        ? 0
        : n.history.length - recent;
    final times = [
      for (final m in n.history.skip(skip))
        if (!m.restored && !m.outgoing && !m.retain) m.timestamp,
    ];
    if (times.length < 3) return null;
    final gaps = [
      for (var i = 1; i < times.length; i++)
        times[i].difference(times[i - 1]).inMilliseconds,
    ]..sort();
    final mid = gaps.length ~/ 2;
    final median = gaps.length.isOdd
        ? gaps[mid]
        : (gaps[mid - 1] + gaps[mid]) ~/ 2;
    return Duration(milliseconds: median);
  }
}
