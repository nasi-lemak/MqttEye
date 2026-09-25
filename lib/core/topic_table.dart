import '../models/dashboard.dart';
import '../models/mqtt_message.dart';
import 'topic_matcher.dart';
import 'topic_tree.dart';

/// One row of a [TopicTable]: a topic matching the filter.
class TopicTableRow {
  TopicTableRow(this.topic, this.key, this.values, this.last);

  final String topic;

  /// The topic levels matched by the filter's wildcards, e.g. `kitchen` for
  /// `sensors/+/temperature`; the full topic when the filter has none.
  final String key;

  /// One value per column.
  final List<Object?> values;
  final MqttMessageRecord last;
}

/// Latest values of every topic matching a wildcard filter, as a table with
/// one column per JSON field.
class TopicTable {
  TopicTable._();

  /// Splits `temperature, humidity` into columns; empty means the whole
  /// payload.
  static List<String> parseFields(String fields) => [
    for (final f in fields.split(','))
      if (f.trim().isNotEmpty) f.trim(),
  ];

  static List<TopicTableRow> build(
    TopicTree tree,
    String filter,
    List<String> fields,
  ) {
    final f = filter.trim();
    if (f.isEmpty || TopicMatcher.validateFilter(f) != null) return const [];
    final columns = fields.isEmpty ? const [''] : fields;
    final probes = [
      for (final c in columns) DashboardTile(type: TileType.value, field: c),
    ];
    final out = <TopicTableRow>[];
    for (final n in tree.allTopics) {
      if (!TopicMatcher.matches(f, n.path)) continue;
      final last = n.last!;
      out.add(
        TopicTableRow(n.path, wildcardKey(f, n.path), [
          for (final p in probes) p.extract(last),
        ], last),
      );
    }
    return out;
  }

  /// A filter covering the "rows" below branch [n]: `n/+` when most of its
  /// children carry values, `n/+/<leaf>` when every child holds the same
  /// single leaf (e.g. `sensors/+/temperature`), else `n/#`.
  static String suggestFilter(TopicNode n) {
    final kids = n.children.values.toList();
    if (kids.isEmpty) return n.path;
    if (kids.where((c) => c.hasValue).length * 2 > kids.length) {
      return '${n.path}/+';
    }
    final leaves = {
      for (final c in kids)
        for (final g in c.children.values)
          if (g.hasValue && !g.hasChildren) g.name,
    };
    if (leaves.length == 1 &&
        kids.every((c) => c.children.containsKey(leaves.first))) {
      return '${n.path}/+/${leaves.first}';
    }
    return '${n.path}/#';
  }

  /// The parts of [topic] matched by `+` and `#` in [filter].
  static String wildcardKey(String filter, String topic) {
    final fl = filter.split('/');
    final tl = topic.split('/');
    final parts = <String>[];
    for (var i = 0; i < fl.length && i < tl.length; i++) {
      if (fl[i] == '+') {
        parts.add(tl[i]);
      } else if (fl[i] == '#') {
        parts.add(tl.sublist(i).join('/'));
        break;
      }
    }
    return parts.isEmpty ? topic : parts.join(' / ');
  }

  /// Orders [rows] by column [column] (-1: key, -2: age); numbers compare
  /// numerically, missing values last.
  static void sort(List<TopicTableRow> rows, int column, bool ascending) {
    int cmp(TopicTableRow a, TopicTableRow b) {
      if (column == -2) return b.last.timestamp.compareTo(a.last.timestamp);
      if (column == -1) return _natural(a.key, b.key);
      final va = a.values[column], vb = b.values[column];
      if (va == null && vb == null) return 0;
      if (va == null) return ascending ? 1 : -1;
      if (vb == null) return ascending ? -1 : 1;
      final na = DashboardTile.asNumber(va), nb = DashboardTile.asNumber(vb);
      if (na != null && nb != null) return na.compareTo(nb);
      return _natural('$va', '$vb');
    }

    rows.sort((a, b) => ascending ? cmp(a, b) : cmp(b, a));
  }

  static int _natural(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());
}
