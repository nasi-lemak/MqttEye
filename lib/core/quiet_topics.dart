import 'topic_tree.dart';
import 'trouble.dart';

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
    // Found silent before the connection broke, and nothing came since.
    if (node.trouble case Trouble(kind: TroubleKind.silent, :final since)
        when since == node.last?.timestamp) {
      return true;
    }
    final usual = usualInterval;
    if (usual == null) return false;
    final limit = usual * QuietTopics.overdueFactor;
    return (observed ?? silentFor) >
        (limit < QuietTopics.minOverdue ? QuietTopics.minOverdue : limit);
  }

  /// Later than usual, but not long enough to call it overdue.
  bool get isLate {
    final usual = usualInterval;
    return usual != null &&
        !isOverdue &&
        (observed ?? silentFor) > usual * 2 + const Duration(seconds: 1);
  }
}

/// Finds topics that stopped sending: the "which sensor died?" view.
class QuietTopics {
  QuietTopics._();

  /// A topic is overdue after this many usual intervals...
  static const overdueFactor = 3;

  /// ...and never sooner than this.
  static const minOverdue = Duration(seconds: 15);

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
          usualInterval(n, recent: 60),
          observed: observed?.call(n),
        ),
      );
    }
    out.sort((a, b) => b.silentFor.compareTo(a.silentFor));
    return out;
  }

  /// The usual interval of a topic that sends steadily, and how long a silence
  /// is out of the ordinary. Null when messages come irregularly: a button
  /// pressed three times and then left alone is not a fault.
  static ({Duration usual, Duration limit})? rhythm(TopicNode n) {
    final gaps = _gaps(n, 20);
    if (gaps.length < 8) return null;
    final median = _median(gaps);
    final even = gaps.where((g) => g >= median * 0.5 && g <= median * 1.5);
    if (median == 0 || even.length < gaps.length * 0.8) return null;
    final long = Duration(
      milliseconds: gaps[(gaps.length * 0.9).floor()] * overdueFactor,
    );
    return (
      usual: Duration(milliseconds: median),
      limit: long < minOverdue ? minOverdue : long,
    );
  }

  /// Median gap between live messages on [n], or null with fewer than
  /// three of them. Retained deliveries don't count: they arrive when
  /// subscribing, not when they were published.
  ///
  /// [recent] limits this to the newest messages.
  static Duration? usualInterval(TopicNode n, {int? recent}) {
    final gaps = _gaps(n, recent);
    return gaps.length < 2 ? null : Duration(milliseconds: _median(gaps));
  }

  /// Milliseconds between live messages, shortest first.
  static List<int> _gaps(TopicNode n, int? recent) {
    final all = n.history.length;
    final gaps = <int>[];
    DateTime? before;
    for (
      var i = recent == null || all <= recent ? 0 : all - recent;
      i < all;
      i++
    ) {
      final m = n.history.elementAt(i);
      if (m.restored || m.outgoing || m.retain) continue;
      if (before != null) {
        gaps.add(m.timestamp.difference(before).inMilliseconds);
      }
      before = m.timestamp;
    }
    return gaps..sort();
  }

  static int _median(List<int> sorted) {
    final mid = sorted.length ~/ 2;
    return sorted.length.isOdd
        ? sorted[mid]
        : (sorted[mid - 1] + sorted[mid]) ~/ 2;
  }
}
