import 'topic_tree.dart';

enum TroubleKind {
  /// Nothing for much longer than usual.
  silent,

  /// Looks like JSON, but can't be read.
  brokenJson,

  /// Fails a check the user set up.
  check,
}

/// What is wrong with a topic, and since when.
class Trouble {
  const Trouble(this.kind, this.since, {this.usual, this.detail});
  final TroubleKind kind;
  final DateTime since;

  /// How often messages usually come, for [TroubleKind.silent].
  final Duration? usual;

  /// Which check failed, and why.
  final String? detail;
}

/// Goes through the topics, a slice at a time, and notes on the tree which
/// ones need attention.
class TroubleScan {
  List<TopicNode> _queue = const [];
  int _at = 0;

  /// Looks at as many topics as fit in [budget]. True when something changed.
  bool step(
    TopicTree tree,
    Trouble? Function(TopicNode node) examine, {
    Duration budget = const Duration(milliseconds: 6),
  }) {
    if (_at >= _queue.length) {
      _queue = tree.allTopics.toList(growable: false);
      _at = 0;
    }
    final clock = Stopwatch()..start();
    var changed = false;
    while (_at < _queue.length) {
      final n = _queue[_at++];
      // Deleted or cleared since the round began.
      if (identical(tree.find(n.path), n) && n.hasValue) {
        if (tree.setTrouble(n, examine(n))) changed = true;
      }
      if (_at & 15 == 0 && clock.elapsed > budget) break;
    }
    return changed;
  }
}
