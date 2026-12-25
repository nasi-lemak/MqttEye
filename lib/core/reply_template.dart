import 'dart:convert';

import '../models/mqtt_message.dart';
import 'json_path.dart';
import 'payload_codec.dart';
import 'placeholders.dart';

/// Fills an auto-reply template from the message that triggered it.
///
/// - `{{payload}}`: the incoming payload as text
/// - `{{value}}`: the value the rule's condition looked at
/// - `{{field:path}}`: a JSON field of the incoming payload
/// - `{{topic}}`, `{{topic:N}}`: the topic, or its level N (0 is the first,
///   -1 the last)
/// - plus all [Placeholders].
class ReplyTemplate {
  ReplyTemplate._();

  static final _pattern = RegExp(
    r'\{\{\s*(payload|value|field|topic)(?::([^}]*))?\s*\}\}',
  );

  static String render(
    String template,
    MqttMessageRecord m, {
    Object? value,
    int counter = 0,
    PlaceholderState? state,
  }) {
    if (!template.contains('{{')) return template;
    final out = template.replaceAllMapped(_pattern, (x) {
      final arg = x.group(2)?.trim();
      switch (x.group(1)) {
        case 'payload':
          return m.decoded.text ?? PayloadCodec.toHex(m.payload);
        case 'value':
          return _text(value);
        case 'field':
          if (arg == null || !m.decoded.isJson) return '';
          return _text(JsonPath.get(m.decoded.json, arg));
        case 'topic':
          if (arg == null) return m.topic;
          final levels = m.topic.split('/');
          final n = int.tryParse(arg);
          if (n == null) return '';
          final i = n < 0 ? levels.length + n : n;
          return i >= 0 && i < levels.length ? levels[i] : '';
      }
      return x.group(0)!;
    });
    return Placeholders.expand(out, counter: counter, state: state);
  }

  static String _text(Object? v) => switch (v) {
    null => '',
    String s => s,
    Map() || List() => jsonEncode(v),
    _ => '$v',
  };
}
