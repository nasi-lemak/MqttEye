import 'dart:collection';
import 'dart:math';

import '../models/mqtt_message.dart';
import 'trouble.dart';
import '../l10n/l10n.dart';

/// Order of sibling nodes in [TopicTree.visibleNodes].
enum TopicSort {
  name,
  recent,
  busiest;

  String get label => switch (this) {
    name => l10n.name,
    recent => l10n.recentlyUpdated,
    busiest => l10n.mostMessages,
  };
}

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

  /// Memory used by [history], as counted by [messageCost].
  int historyCost = 0;

  /// Number of messages received on exactly this topic.
  int messageCount = 0;
  int _restoredCount = 0;

  /// Number of messages received on this topic and all descendants.
  int subtreeMessageCount = 0;

  /// Number of topics (nodes with a value) in this subtree, including self.
  int subtreeTopicCount = 0;

  /// What is wrong with this topic; set by [TopicTree.setTrouble].
  Trouble? get trouble => _trouble;
  Trouble? _trouble;

  /// Number of topics with trouble in this subtree, including self.
  int subtreeTrouble = 0;

  /// Last time any message arrived in this subtree.
  DateTime? subtreeUpdatedAt;

  /// The broker delivered a stored message for this topic. Later live messages
  /// don't change that: they come without the retain flag even when they
  /// replaced the stored one.
  bool get knownRetained => _knownRetained;
  bool _knownRetained = false;

  /// When this level first appeared, to hide newcomers while paused.
  DateTime? firstSeen;

  /// The message that was current at [t], or null when it is no longer in
  /// memory (or there was none).
  MqttMessageRecord? valueAt(DateTime t) {
    for (final m in history.toList().reversed) {
      if (!m.timestamp.isAfter(t)) return m;
    }
    return null;
  }

  /// UI state; change it through [TopicTree.setExpanded].
  bool get expanded => _expanded ?? false;

  /// Null until someone opened or closed it.
  bool? _expanded;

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

/// One line of the tree view. Levels that carry no value and lead to a single
/// sub-level are folded into one row (`plant/hall-2/line-3`).
class TreeRow {
  const TreeRow(this.node, this.label, this.depth, this.folded);

  /// The deepest node this row stands for.
  final TopicNode node;

  /// Level names from the parent row's node down to [node].
  final String label;

  /// Indentation level (number of rows above this one in its branch).
  final int depth;

  /// How many levels above [node] are part of this row.
  final int folded;

  /// [node] and the levels folded into it.
  Iterable<TopicNode> get nodes sync* {
    TopicNode? n = node;
    for (var i = 0; i <= folded && n != null; i++) {
      yield n;
      n = n.parent;
    }
  }
}

/// Sorts topic levels "naturally" so that `sensor2` comes before `sensor10`.
int _compareTopicLevels(String a, String b) {
  final ra = _chunk.allMatches(a).toList();
  final rb = _chunk.allMatches(b).toList();
  for (var i = 0; i < ra.length && i < rb.length; i++) {
    final ca = ra[i].group(0)!;
    final cb = rb[i].group(0)!;
    int c;
    if (_isDigit(ca) && _isDigit(cb)) {
      // Compare digit runs as numbers without parsing (any length):
      // ignore leading zeros, then shorter is smaller, then lexically.
      final ta = ca.replaceFirst(_leadingZeros, '');
      final tb = cb.replaceFirst(_leadingZeros, '');
      c = ta.length.compareTo(tb.length);
      if (c == 0) c = ta.compareTo(tb);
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
final _leadingZeros = RegExp(r'^0+(?=\d)');
bool _isDigit(String chunk) {
  final c = chunk.codeUnitAt(0);
  return c >= 0x30 && c <= 0x39;
}

/// A tree of every topic seen during a session, similar to MQTT Explorer.
class TopicTree {
  TopicTree({
    this.maxHistoryPerTopic = 100,
    this.maxHistoryCost = 96 * 1024 * 1024,
    this.maxTopics = 200000,
  });

  int maxHistoryPerTopic;

  /// Limit for all histories together, in bytes as counted by [messageCost].
  /// Without it, 200 messages each on 50,000 topics, or a few cameras, would
  /// use more memory than a phone gives an app.
  final int maxHistoryCost;

  /// Topics beyond this are not added: a client that puts a new number into
  /// every topic would otherwise fill the memory.
  final int maxTopics;

  /// What keeping [m] costs: its payload plus about what the objects around
  /// it take.
  static int messageCost(MqttMessageRecord m) => m.size + 300;

  /// When to trim next. Above [maxHistoryCost] if the latest values alone
  /// need more, which can't be trimmed.
  late int _trimAbove = maxHistoryCost;

  int get historyCost => _historyCost;
  int _historyCost = 0;

  /// How often old messages were dropped to stay below [maxHistoryCost].
  int get memoryTrims => _memoryTrims;
  int _memoryTrims = 0;

  /// Messages on topics that were not added because of [maxTopics].
  int get messagesOnIgnoredTopics => _ignored;
  int _ignored = 0;

  final TopicNode root = TopicNode.root();
  final Map<String, TopicNode> _index = {};

  /// Number of distinct topics that currently hold a value.
  int get topicCount => root.subtreeTopicCount;

  int get totalMessages => root.subtreeMessageCount;

  /// Without those remembered from the last time the app ran.
  int get receivedMessages => totalMessages - _restoredCount;
  int _restoredCount = 0;

  /// Number of topics whose latest message is retained.
  int get retainedCount => _retained;
  int _retained = 0;

  /// Bumped whenever nodes are added/removed or expansion changes, so views
  /// can cache [visibleNodes].
  int get structureVersion => _structureVersion;
  int _structureVersion = 0;

  List<TopicNode>? _visibleCache;
  String? _visibleCacheQuery;
  int _visibleCacheVersion = -1;
  TopicSort? _visibleCacheSort;
  int _visibleCacheData = -1;

  /// Bumped on every message; sorted views depend on it.
  int _dataVersion = 0;

  Iterable<TopicNode> get allTopics => _index.values.where((n) => n.hasValue);

  Iterable<String> get allTopicNames =>
      _index.values.where((n) => n.hasValue).map((n) => n.path);

  TopicNode? find(String topic) => _index[topic];

  /// Adds [msg] to the tree. Returns the node the message was stored on, or
  /// null when the message deleted a retained topic or [maxTopics] is
  /// reached.
  TopicNode? add(MqttMessageRecord msg) {
    // An empty retained message deletes the retained value on the broker.
    if (msg.retain && msg.payload.isEmpty) {
      remove(msg.topic, msg.timestamp);
      return null;
    }

    // Fast path: known topics skip the (sorted, natural-compare) tree walk.
    var node = _index[msg.topic];
    if (node == null) {
      if (_index.length >= maxTopics) {
        _ignored++;
        return null;
      }
      node = _insert(msg.topic, msg.timestamp);
    }

    final isNewTopic = !node.hasValue;
    // What was remembered may be gone from the broker since. If it is still
    // stored there, it is delivered again.
    if (msg.retain && !msg.restored && !node.knownRetained) {
      node._knownRetained = true;
      _retained++;
    }
    // A level that gains a value of its own can't be folded away any more.
    if (isNewTopic && node.hasChildren) _structureVersion++;
    node.history.addLast(msg);
    final cost = messageCost(msg);
    node.historyCost += cost;
    _historyCost += cost;
    _trim(node, msg.timestamp);
    if (_historyCost > _trimAbove) _trimToBudget();
    node.messageCount++;
    if (msg.restored) {
      node._restoredCount++;
      _restoredCount++;
    }
    _dataVersion++;

    TopicNode? n = node;
    while (n != null) {
      n.subtreeMessageCount++;
      if (isNewTopic) n.subtreeTopicCount++;
      n.subtreeUpdatedAt = msg.timestamp;
      n = n.parent;
    }
    return node;
  }

  TopicNode _insert(String topic, DateTime at) {
    var node = root;
    for (final level in topic.split('/')) {
      node = node.children.putIfAbsent(level, () {
        final n = TopicNode._(level, node)..firstSeen = at;
        _index[n.path] = n;
        _structureVersion++;
        return n;
      });
    }
    return node;
  }

  /// Topics that need attention.
  Iterable<TopicNode> get troubled => _troubled;
  final _troubled = <TopicNode>{};

  /// True when that changed what there is to see.
  bool setTrouble(TopicNode node, Trouble? t) {
    final before = node._trouble;
    node._trouble = t;
    if ((before == null) != (t == null)) {
      for (TopicNode? n = node; n != null; n = n.parent) {
        n.subtreeTrouble += t == null ? -1 : 1;
      }
      t == null ? _troubled.remove(node) : _troubled.add(node);
      return true;
    }
    return before?.kind != t?.kind || before?.detail != t?.detail;
  }

  /// Removes the value stored on [topic] (e.g. after its retained message was
  /// cleared) and prunes empty ancestors.
  void remove(String topic, [DateTime? at]) {
    at ??= DateTime.now();
    final node = _index[topic];
    if (node == null || !node.hasValue) return;
    setTrouble(node, null);
    if (node.knownRetained) _retained--;
    node._knownRetained = false;
    node.history.clear();
    _historyCost -= node.historyCost;
    node.historyCost = 0;
    TopicNode? n = node;
    while (n != null) {
      n.subtreeTopicCount--;
      n.subtreeMessageCount -= node.messageCount;
      n.subtreeUpdatedAt = at;
      n = n.parent;
    }
    node.messageCount = 0;
    _restoredCount -= node._restoredCount;
    node._restoredCount = 0;
    _prune(node);
    _structureVersion++;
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
      if (n.hasValue) _trim(n, n.last!.timestamp);
    }
  }

  /// Topics (e.g. on the dashboard) that keep up to [longHistoryAge] of
  /// history instead of [maxHistoryPerTopic] messages.
  Set<String> get longHistoryTopics => _longTopics;
  Set<String> _longTopics = const {};
  Duration longHistoryAge = Duration.zero;

  /// Cap for long histories, whatever their age.
  static const longHistoryMaxPoints = 10000;

  void setLongHistory(Set<String> topics, Duration age) {
    final before = _longTopics;
    _longTopics = topics;
    longHistoryAge = age;
    for (final t in {...before, ...topics}) {
      final n = _index[t];
      if (n != null && n.hasValue) _trim(n, n.last!.timestamp);
    }
  }

  void _trim(TopicNode node, DateTime now) {
    final h = node.history;
    if (longHistoryAge > Duration.zero && _longTopics.contains(node.path)) {
      while (h.length > longHistoryMaxPoints) {
        _dropFirst(node);
      }
      final cutoff = now.subtract(longHistoryAge);
      // Keep at least the normal amount, however old.
      while (h.length > maxHistoryPerTopic &&
          h.first.timestamp.isBefore(cutoff)) {
        _dropFirst(node);
      }
      return;
    }
    while (h.length > maxHistoryPerTopic) {
      _dropFirst(node);
    }
  }

  void _dropFirst(TopicNode node) {
    final cost = messageCost(node.history.removeFirst());
    node.historyCost -= cost;
    _historyCost -= cost;
  }

  /// Drops old messages, from the topics using most memory first, until a
  /// quarter of the budget is free. Every topic keeps its latest value.
  void _trimToBudget() {
    _memoryTrims++;
    final goal = maxHistoryCost * 3 ~/ 4;
    var limit = 0;
    for (final n in _index.values) {
      if (n.historyCost > limit) limit = n.historyCost;
    }
    while (_historyCost > goal && limit > 1) {
      limit ~/= 2;
      for (final n in _index.values) {
        while (n.historyCost > limit && n.history.length > 1) {
          _dropFirst(n);
        }
        if (_historyCost <= goal) {
          _trimAbove = maxHistoryCost;
          return;
        }
      }
    }
    _trimAbove = max(maxHistoryCost, _historyCost + maxHistoryCost ~/ 8);
  }

  void clear() {
    _historyCost = 0;
    _trimAbove = maxHistoryCost;
    _memoryTrims = 0;
    _ignored = 0;
    root.children.clear();
    root.subtreeMessageCount = 0;
    root.subtreeTopicCount = 0;
    root.subtreeTrouble = 0;
    _troubled.clear();
    root.subtreeUpdatedAt = null;
    _index.clear();
    _retained = 0;
    _restoredCount = 0;
    _structureVersion++;
  }

  /// Returns the visible rows for a tree list view.
  ///
  /// Without a [query] this respects each node's [TopicNode.expanded] flag.
  /// With a query, every node whose path (or friendly name in [names])
  /// contains the query, case insensitive, is shown together with its
  /// ancestors; a branch matched by name also shows everything below it.
  ///
  /// Siblings are ordered by [sort]. The result is cached until the tree
  /// structure or expansion changes (and, for [TopicSort.recent] and
  /// [TopicSort.busiest], until new messages arrive).
  List<TopicNode> visibleNodes({
    String query = '',
    TopicSort sort = TopicSort.name,
    Map<String, String> names = const {},
  }) {
    final q = query.trim().toLowerCase();
    final data = sort == TopicSort.name ? 0 : _dataVersion;
    if (_visibleCache != null &&
        _visibleCacheQuery == q &&
        _visibleCacheSort == sort &&
        _visibleCacheData == data &&
        _visibleCacheVersion == _structureVersion) {
      return _visibleCache!;
    }
    final out = _computeVisible(q, sort, names);
    _visibleCache = out;
    _visibleCacheQuery = q;
    _visibleCacheSort = sort;
    _visibleCacheData = data;
    _visibleCacheVersion = _structureVersion;
    return out;
  }

  /// Like [visibleNodes], as rows with single-child levels folded together.
  /// The same list instance is returned until something changed.
  List<TreeRow> visibleRows({
    String query = '',
    TopicSort sort = TopicSort.name,
    Map<String, String> names = const {},
  }) {
    final nodes = visibleNodes(query: query, sort: sort, names: names);
    if (identical(nodes, _rowsFor)) return _rows;
    bool leadsOn(TopicNode n) =>
        !n.hasValue && n.children.length == 1 && !names.containsKey(n.path);
    final rows = <TreeRow>[];
    final depths = <TopicNode, int>{};
    void add(TopicNode start) {
      var n = start;
      var folded = 0;
      final label = StringBuffer(n.name.isEmpty ? '∅' : n.name);
      while (leadsOn(n)) {
        n = n.children.values.first;
        folded++;
        label.write('/${n.name.isEmpty ? '∅' : n.name}');
      }
      final depth = start.parent == null || start.parent!.isRoot
          ? 0
          : (depths[start.parent] ?? 0) + 1;
      depths[n] = depth;
      rows.add(TreeRow(n, label.toString(), depth, folded));
    }

    if (query.trim().isEmpty) {
      // Walk again rather than using [nodes]: a folded row can be open while
      // the levels inside it are not.
      void walk(TopicNode parent) {
        for (final c in _ordered(parent, sort)) {
          add(c);
          final n = rows.last.node;
          if (n.expanded) walk(n);
        }
      }

      walk(root);
    } else {
      for (final n in nodes) {
        final up = n.parent!;
        if (up.isRoot || !leadsOn(up)) add(n);
      }
    }
    _rows = rows;
    _rowsFor = nodes;
    return _rows;
  }

  List<TopicNode>? _rowsFor;
  List<TreeRow> _rows = const [];

  /// Opens or closes [row], including the levels folded into it, so it looks
  /// the same when one of those gains another child.
  void setRowExpanded(TreeRow row, bool expanded) {
    for (final n in row.nodes) {
      n._expanded = expanded;
    }
    _structureVersion++;
  }

  /// A tree with at most this many topics is shown open.
  static const smallTree = 25;

  /// Makes the first look at a broker more than a few closed lines: opens a
  /// small tree, or the only row there is. Never against the user, and only
  /// once the first burst of stored messages is in: others may follow.
  bool openFirstLook(List<TreeRow> rows, DateTime now) {
    bool untouched(TopicNode n) =>
        n._expanded == null &&
        n.hasChildren &&
        !n.path.startsWith(r'$') &&
        now.difference(n.firstSeen ?? now) >= const Duration(seconds: 1);
    final system = _index[r'$SYS']?.subtreeTopicCount ?? 0;
    var opened = false;
    if (topicCount - system <= smallTree) {
      for (final n in _index.values) {
        if (!untouched(n)) continue;
        n._expanded = true;
        opened = true;
      }
    } else if (rows.length == 1 && untouched(rows.single.node)) {
      setRowExpanded(rows.single, true);
      return true;
    }
    if (opened) _structureVersion++;
    return opened;
  }

  /// Opens everything above [topic]. False when there is no such topic.
  bool reveal(String topic) {
    final n = _index[topic];
    if (n == null) return false;
    for (final a in n.ancestors) {
      a._expanded = true;
    }
    _structureVersion++;
    return true;
  }

  Iterable<TopicNode> _ordered(TopicNode n, TopicSort sort) {
    switch (sort) {
      case TopicSort.name:
        return n.children.values;
      case TopicSort.recent:
        final epoch = DateTime.fromMillisecondsSinceEpoch(0);
        return n.children.values.toList()..sort(
          (a, b) => (b.subtreeUpdatedAt ?? epoch).compareTo(
            a.subtreeUpdatedAt ?? epoch,
          ),
        );
      case TopicSort.busiest:
        return n.children.values.toList()..sort(
          (a, b) => b.subtreeMessageCount.compareTo(a.subtreeMessageCount),
        );
    }
  }

  List<TopicNode> _computeVisible(
    String q,
    TopicSort sort,
    Map<String, String> names,
  ) {
    final out = <TopicNode>[];
    if (q.isEmpty) {
      void walk(TopicNode n) {
        for (final c in _ordered(n, sort)) {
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
    for (final e in names.entries) {
      if (!e.value.toLowerCase().contains(q)) continue;
      final n = _index[e.key];
      if (n == null) continue;
      include.addAll(n.descendants());
      include.addAll(n.ancestors);
    }
    void walk(TopicNode n) {
      for (final c in _ordered(n, sort)) {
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
      n._expanded = expanded;
    }
    _structureVersion++;
  }

  /// Forces [visibleNodes] to recompute, e.g. after topic names changed.
  void invalidate() => _structureVersion++;

  void setExpanded(TopicNode node, bool expanded) {
    if (node._expanded == expanded) return;
    node._expanded = expanded;
    _structureVersion++;
  }

  /// Top [count] topics ranked by number of messages.
  List<TopicNode> busiestTopics(int count) {
    final list = allTopics.toList()
      ..sort((a, b) => b.messageCount.compareTo(a.messageCount));
    return list.take(count).toList();
  }
}
