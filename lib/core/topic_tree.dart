import 'dart:collection';

import '../models/mqtt_message.dart';

/// A node in the hierarchical topic tree (one per topic level).
class TopicNode {
  TopicNode._(this.name, this.parent)
    : path = parent == null || parent.isRoot ? name : '${parent.path}/$name',
      depth = parent == null ? -1 : parent.depth + 1;

  TopicNode.root() : name = '', path = '', parent = null, depth = -1;

  /// This level's name, e.g. `temperature`.
  final String name;

  /// Full topic, e.g. `home/kitchen/temperature`.
  final String path;
  final TopicNode? parent;

  /// Depth in the tree; top level nodes have depth 0.
  final int depth;

  final SplayTreeMap<String, TopicNode> children =
      SplayTreeMap<String, TopicNode>(_compareTopicLevels);

  /// Messages received on exactly this topic, newest last.
  final ListQueue<MqttMessageRecord> history = ListQueue<MqttMessageRecord>();

  /// Number of messages received on exactly this topic.
  int messageCount = 0;

  /// Number of messages received on this topic and all descendants.
  int subtreeMessageCount = 0;

  /// Number of topics (nodes with a value) in this subtree, including self.
  int subtreeTopicCount = 0;

  /// Last time any message arrived in this subtree.
  DateTime? subtreeUpdatedAt;

  /// UI state.
  bool expanded = false;

  bool get isRoot => parent == null;
  bool get hasChildren => children.isNotEmpty;
  bool get hasValue => history.isNotEmpty;
  MqttMessageRecord? get last => history.isEmpty ? null : history.last;

  /// Previous value, useful for diffing.
  MqttMessageRecord? get previous =>
      history.length < 2 ? null : history.elementAt(history.length - 2);

  Iterable<TopicNode> get ancestors sync* {
    var n = parent;
    while (n != null && !n.isRoot) {
      yield n;
      n = n.parent;
    }
  }

  /// Walks this node and all of its descendants depth first.
  Iterable<TopicNode> descendants({bool includeSelf = true}) sync* {
    if (includeSelf) yield this;
    for (final c in children.values) {
      yield* c.descendants();
    }
  }

  @override
  String toString() => 'TopicNode($path)';
}

/// Sorts topic levels "naturally" so that `sensor2` comes before `sensor10`.
int _compareTopicLevels(String a, String b) {
  final ra = _chunk.allMatches(a).toList();
  final rb = _chunk.allMatches(b).toList();
  for (var i = 0; i < ra.length && i < rb.length; i++) {
    final ca = ra[i].group(0)!;
    final cb = rb[i].group(0)!;
    final na = int.tryParse(ca);
    final nb = int.tryParse(cb);
    int c;
    if (na != null && nb != null) {
      c = na.compareTo(nb);
      if (c == 0) c = ca.length.compareTo(cb.length);
    } else {
      c = ca.toLowerCase().compareTo(cb.toLowerCase());
      if (c == 0) c = ca.compareTo(cb);
    }
    if (c != 0) return c;
  }
  final c = ra.length.compareTo(rb.length);
  return c != 0 ? c : a.compareTo(b);
}

final _chunk = RegExp(r'\d+|\D+');

/// A tree of every topic seen during a session, similar to MQTT Explorer.
class TopicTree {
  TopicTree({this.maxHistoryPerTopic = 100});

  int maxHistoryPerTopic;

  final TopicNode root = TopicNode.root();
  final Map<String, TopicNode> _index = {};

  /// Number of distinct topics that currently hold a value.
  int get topicCount => root.subtreeTopicCount;

  int get totalMessages => root.subtreeMessageCount;

  int get retainedCount =>
      _index.values.where((n) => n.last?.retain ?? false).length;

  Iterable<TopicNode> get allTopics => _index.values.where((n) => n.hasValue);

  Iterable<String> get allTopicNames =>
      _index.values.where((n) => n.hasValue).map((n) => n.path);

  TopicNode? find(String topic) => _index[topic];

  /// Adds [msg] to the tree. Returns the node the message was stored on, or
  /// null when the message deleted a retained topic.
  TopicNode? add(MqttMessageRecord msg) {
    // An empty retained message deletes the retained value on the broker.
    if (msg.retain && msg.payload.isEmpty) {
      remove(msg.topic, msg.timestamp);
      return null;
    }

    final levels = msg.topic.split('/');
    var node = root;
    for (final level in levels) {
      node = node.children.putIfAbsent(level, () {
        final n = TopicNode._(level, node);
        _index[n.path] = n;
        return n;
      });
    }

    final isNewTopic = !node.hasValue;
    node.history.addLast(msg);
    while (node.history.length > maxHistoryPerTopic) {
      node.history.removeFirst();
    }
    node.messageCount++;

    TopicNode? n = node;
    while (n != null) {
      n.subtreeMessageCount++;
      if (isNewTopic) n.subtreeTopicCount++;
      n.subtreeUpdatedAt = msg.timestamp;
      n = n.parent;
    }
    return node;
  }

  /// Removes the value stored on [topic] (e.g. after its retained message was
  /// cleared) and prunes empty ancestors.
  void remove(String topic, [DateTime? at]) {
    at ??= DateTime.now();
    final node = _index[topic];
    if (node == null || !node.hasValue) return;
    node.history.clear();
    TopicNode? n = node;
    while (n != null) {
      n.subtreeTopicCount--;
      n.subtreeMessageCount -= node.messageCount;
      n.subtreeUpdatedAt = at;
      n = n.parent;
    }
    node.messageCount = 0;
    _prune(node);
  }

  /// Removes [node] and empty ancestors that carry no value.
  void _prune(TopicNode node) {
    TopicNode? n = node;
    while (n != null && !n.isRoot && !n.hasValue && !n.hasChildren) {
      n.parent!.children.remove(n.name);
      _index.remove(n.path);
      n = n.parent;
    }
  }

  void applyHistoryLimit(int limit) {
    maxHistoryPerTopic = limit;
    for (final n in _index.values) {
      while (n.history.length > limit) {
        n.history.removeFirst();
      }
    }
  }

  void clear() {
    root.children.clear();
    root.subtreeMessageCount = 0;
    root.subtreeTopicCount = 0;
    root.subtreeUpdatedAt = null;
    _index.clear();
  }

  /// Returns the visible rows for a tree list view.
  ///
  /// Without a [query] this respects each node's [TopicNode.expanded] flag.
  /// With a query, every node whose path contains the query (case
  /// insensitive) is shown together with its ancestors.
  List<TopicNode> visibleNodes({String query = ''}) {
    final out = <TopicNode>[];
    final q = query.trim().toLowerCase();
    if (q.isEmpty) {
      void walk(TopicNode n) {
        for (final c in n.children.values) {
          out.add(c);
          if (c.expanded) walk(c);
        }
      }

      walk(root);
      return out;
    }

    // Collect matching nodes, then include their ancestors.
    final include = <TopicNode>{};
    for (final n in _index.values) {
      if (n.path.toLowerCase().contains(q)) {
        include.add(n);
        include.addAll(n.ancestors);
      }
    }
    void walk(TopicNode n) {
      for (final c in n.children.values) {
        if (include.contains(c)) {
          out.add(c);
          walk(c);
        }
      }
    }

    walk(root);
    return out;
  }

  void setExpandedAll(bool expanded, {TopicNode? from}) {
    for (final n in (from ?? root).descendants(includeSelf: from != null)) {
      n.expanded = expanded;
    }
  }

  /// Top [count] topics ranked by number of messages.
  List<TopicNode> busiestTopics(int count) {
    final list = allTopics.toList()
      ..sort((a, b) => b.messageCount.compareTo(a.messageCount));
    return list.take(count).toList();
  }
}
