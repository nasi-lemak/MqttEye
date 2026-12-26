import 'dart:math';

import '../core/json_text.dart';
import '../core/json_path.dart';
import '../core/payload_codec.dart';
import '../core/topic_matcher.dart';
import 'mqtt_message.dart';
import '../l10n/l10n.dart';

enum FieldType {
  any,
  number,
  string,
  boolean,
  object,
  array;

  String get label => switch (this) {
    any => l10n.any,
    number => l10n.number,
    string => l10n.text,
    boolean => l10n.boolean,
    object => l10n.object,
    array => l10n.list,
  };

  static FieldType of(Object? v) => switch (v) {
    num() || JsonNumber() => number,
    String() => string,
    bool() => boolean,
    Map() => object,
    List() => array,
    _ => any,
  };

  bool accepts(Object? v) => this == any || of(v) == this;
}

/// What one JSON field must look like.
class FieldExpectation {
  FieldExpectation({
    this.path = '',
    this.required = true,
    this.type = FieldType.any,
    this.min,
    this.max,
    this.allowed = '',
  });

  String path;
  bool required;
  FieldType type;
  double? min;
  double? max;

  /// Comma-separated allowed values (e.g. `on, off`); empty allows any.
  String allowed;

  List<String> get allowedValues => [
    for (final a in allowed.split(','))
      if (a.trim().isNotEmpty) a.trim(),
  ];

  Map<String, dynamic> toJson() => {
    'path': path,
    'required': required,
    'type': type.name,
    if (min != null) 'min': min,
    if (max != null) 'max': max,
    if (allowed.isNotEmpty) 'allowed': allowed,
  };

  factory FieldExpectation.fromJson(Map<String, dynamic> j) => FieldExpectation(
    path: j['path'] as String? ?? '',
    required: j['required'] as bool? ?? true,
    type: FieldType.values.firstWhere(
      (t) => t.name == j['type'],
      orElse: () => FieldType.any,
    ),
    min: (j['min'] as num?)?.toDouble(),
    max: (j['max'] as num?)?.toDouble(),
    allowed: j['allowed'] as String? ?? '',
  );
}

/// Expectations for the payloads on some topics ("a lightweight schema"):
/// catches devices that send malformed, incomplete or out-of-range data.
class PayloadCheck {
  PayloadCheck({
    String? id,
    this.name = '',
    this.enabled = true,
    this.topicFilter = '',
    this.mustBeJson = true,
    this.maxBytes = 0,
    this.notify = false,
    List<FieldExpectation>? fields,
  }) : id = id ?? _newId(),
       fields = fields ?? [];

  final String id;
  String name;
  bool enabled;
  String topicFilter;
  bool mustBeJson;

  /// Largest allowed payload; 0 for no limit.
  int maxBytes;

  /// Raise an alert (with a system notification) for problems.
  bool notify;
  List<FieldExpectation> fields;

  static final _rand = Random();
  static String _newId() =>
      'c${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get displayName => name.trim().isNotEmpty ? name.trim() : topicFilter;

  bool appliesTo(MqttMessageRecord m) =>
      enabled &&
      !m.outgoing &&
      !m.restored &&
      m.payload.isNotEmpty &&
      TopicMatcher.matches(topicFilter, m.topic);

  /// Problems with [m]; empty when it passes.
  List<String> problems(MqttMessageRecord m) {
    final out = <String>[];
    if (maxBytes > 0 && m.size > maxBytes) {
      out.add(
        l10n.sizeIsOver(
          PayloadCodec.formatBytes(m.size),
          PayloadCodec.formatBytes(maxBytes),
        ),
      );
    }
    final d = m.decoded;
    if (!d.isJson) {
      if (mustBeJson || fields.isNotEmpty) out.add(l10n.notValidJson);
      return out;
    }
    for (final f in fields) {
      if (f.path.trim().isEmpty) continue;
      final v = JsonPath.get(d.json, f.path);
      if (v == null) {
        if (f.required) out.add(l10n.missing(f.path));
        continue;
      }
      if (!f.type.accepts(v)) {
        out.add(
          l10n.expectedGot(
            f.path,
            f.type.label.toLowerCase(),
            FieldType.of(v).label.toLowerCase(),
          ),
        );
        continue;
      }
      if (v is num) {
        if (f.min != null && v < f.min!) {
          out.add(l10n.isBelow(f.path, v, _n(f.min!)));
        }
        if (f.max != null && v > f.max!) {
          out.add(l10n.isAbove(f.path, v, _n(f.max!)));
        }
      }
      final allowed = f.allowedValues;
      if (allowed.isNotEmpty && !allowed.contains('$v')) {
        out.add(l10n.isNotOneOf(f.path, v, allowed.join(', ')));
      }
    }
    return out;
  }

  static String _n(double v) => v == v.roundToDouble() ? '${v.toInt()}' : '$v';

  /// Expectations inferred from sample payloads: every scalar field present
  /// in all of them becomes required with the type it had.
  static List<FieldExpectation> learn(Iterable<MqttMessageRecord> samples) {
    Map<String, FieldType>? common;
    for (final m in samples) {
      if (!m.decoded.isJson) continue;
      final json = m.decoded.json;
      final types = {
        for (final p in JsonPath.scalarPaths(json, limit: 40))
          p: FieldType.of(JsonPath.get(json, p)),
      };
      if (common == null) {
        common = types;
      } else {
        common.removeWhere((p, t) => types[p] != t);
      }
    }
    return [
      for (final e in (common ?? const <String, FieldType>{}).entries)
        FieldExpectation(path: e.key, type: e.value),
    ];
  }

  PayloadCheck copy() => PayloadCheck.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'enabled': enabled,
    'topicFilter': topicFilter,
    'mustBeJson': mustBeJson,
    if (maxBytes > 0) 'maxBytes': maxBytes,
    if (notify) 'notify': true,
    'fields': fields.map((f) => f.toJson()).toList(),
  };

  factory PayloadCheck.fromJson(Map<String, dynamic> j) => PayloadCheck(
    id: j['id'] as String?,
    name: j['name'] as String? ?? '',
    enabled: j['enabled'] as bool? ?? true,
    topicFilter: j['topicFilter'] as String? ?? '',
    mustBeJson: j['mustBeJson'] as bool? ?? true,
    maxBytes: (j['maxBytes'] as num?)?.toInt() ?? 0,
    notify: j['notify'] as bool? ?? false,
    fields: (j['fields'] as List?)
        ?.map((e) => FieldExpectation.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

/// A failed check on one message.
class CheckFailure {
  CheckFailure(this.check, this.topic, this.problems, this.time);
  final PayloadCheck check;
  final String topic;
  final List<String> problems;
  final DateTime time;
}
