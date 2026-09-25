import 'dart:convert';

import 'topic_tree.dart';

/// Turns a branch of the topic tree into one nested JSON object, e.g.
/// `{"kitchen": {"temperature": 21.5, "lamp": {"state": "ON"}}}`.
class TreeExport {
  TreeExport._();

  /// Key used for a topic's own value when it also has sub-topics.
  static const valueKey = '_value';

  /// The contents of [node] (its value and everything below it).
  static Object? toJson(TopicNode node) {
    if (!node.hasChildren) return _value(node);
    final out = <String, Object?>{};
    if (node.hasValue) out[valueKey] = _value(node);
    for (final c in node.children.values) {
      out[c.name] = toJson(c);
    }
    return out;
  }

  static String toText(TopicNode node) =>
      const JsonEncoder.withIndent('  ').convert(toJson(node));

  static Object? _value(TopicNode n) {
    final m = n.last;
    if (m == null) return null;
    final d = m.decoded;
    if (d.isEmpty) return '';
    if (d.isJson) return d.json;
    if (d.text != null) return d.text;
    return 'base64:${base64Encode(m.payload)}';
  }
}
