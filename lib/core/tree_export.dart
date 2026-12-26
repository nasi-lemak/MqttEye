import 'dart:convert';

import '../models/mqtt_message.dart';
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

  /// The same from single messages, whose first [skip] topic levels are left
  /// out.
  static Object? fromMessages(
    Iterable<MqttMessageRecord> messages, {
    int skip = 0,
  }) {
    final root = _Branch();
    for (final m in messages) {
      var b = root;
      for (final level in m.topic.split('/').skip(skip)) {
        b = b.children.putIfAbsent(level, _Branch.new);
      }
      // Two topics can look the same once parts of them are hidden.
      if (b.last != null) {
        var n = 2;
        while (root.children.containsKey('${m.topic} ($n)')) {
          n++;
        }
        b = root.children['${m.topic} ($n)'] = _Branch();
      }
      b.last = m;
    }
    Object? json(_Branch b) => b.children.isEmpty
        ? _message(b.last)
        : {
            if (b.last != null) valueKey: _message(b.last),
            for (final e in b.children.entries) e.key: json(e.value),
          };
    return json(root);
  }

  static Object? _value(TopicNode n) => _message(n.last);

  static Object? _message(MqttMessageRecord? m) {
    if (m == null) return null;
    final d = m.decoded;
    if (d.isEmpty) return '';
    if (d.isJson) return d.json;
    if (d.text != null) return d.text;
    return 'base64:${base64Encode(m.payload)}';
  }
}

class _Branch {
  MqttMessageRecord? last;
  final children = <String, _Branch>{};
}
