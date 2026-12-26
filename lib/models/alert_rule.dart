import 'dart:math';

import '../core/json_path.dart';
import '../core/json_text.dart';
import '../core/payload_codec.dart';
import '../core/topic_matcher.dart';
import 'mqtt_message.dart';
import '../l10n/l10n.dart';

enum AlertCondition {
  any(false),
  changed(false),
  equals(true),
  notEquals(true),
  contains(true),
  above(true),
  below(true),
  silent(true);

  const AlertCondition(this.needsValue);
  String get label => switch (this) {
    any => l10n.anyMessage,
    changed => l10n.valueChanged,
    equals => l10n.equals,
    notEquals => l10n.doesNotEqual,
    contains => l10n.contains,
    above => l10n.greaterThan,
    below => l10n.lessThan,
    silent => l10n.noMessageFor,
  };
  final bool needsValue;

  /// Can stay true from one message to the next, unlike an event.
  bool get lasts => this != any && this != changed && this != silent;
}

/// "Notify me when..." rule evaluated against incoming messages.
class AlertRule {
  AlertRule({
    String? id,
    this.name = '',
    this.enabled = true,
    this.topicFilter = '',
    this.field = '',
    this.condition = AlertCondition.above,
    this.value = '',
    this.cooldownSeconds = 60,
    this.ignoreRetained = true,
    this.notify = true,
  }) : id = id ?? _newId();

  final String id;
  String name;
  bool enabled;

  /// Topic or wildcard filter, e.g. `sensors/+/temperature`.
  String topicFilter;

  /// Optional JSON path inside the payload.
  String field;
  AlertCondition condition;

  /// Comparison value (text or number depending on [condition]).
  String value;

  /// Minimum time between two alerts for the same topic.
  int cooldownSeconds;

  /// Skip retained messages (usually old state replayed on subscribe).
  bool ignoreRetained;

  /// Show a system notification (otherwise in-app only).
  bool notify;

  static final _rand = Random();
  static String _newId() =>
      'a${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get displayName => name.trim().isNotEmpty ? name.trim() : describe();

  /// Human readable description, e.g. `pump/temp > 80`.
  String describe() {
    final subject = field.isEmpty ? topicFilter : '$topicFilter › $field';
    return switch (condition) {
      AlertCondition.any => l10n.anyMessageOn(subject),
      AlertCondition.changed => l10n.changed(subject),
      AlertCondition.equals => '$subject = $value',
      AlertCondition.notEquals => '$subject ≠ $value',
      AlertCondition.contains => l10n.contains2(subject, value),
      AlertCondition.above => '$subject > $value',
      AlertCondition.below => '$subject < $value',
      AlertCondition.silent => l10n.noMessageForMin(topicFilter, value),
    };
  }

  /// For [AlertCondition.silent]: how long a topic may stay quiet. [value]
  /// holds minutes.
  Duration? get silence {
    final minutes = double.tryParse(value.trim());
    if (condition != AlertCondition.silent || minutes == null || minutes <= 0) {
      return null;
    }
    return Duration(milliseconds: (minutes * 60000).round());
  }

  /// Extracts the compared value from [m] (text form).
  Object? extract(MqttMessageRecord m) {
    final d = m.decoded;
    if (field.trim().isEmpty) {
      return d.isStructured
          ? d.text
          : (d.text ?? PayloadCodec.toHex(m.payload));
    }
    return d.isJson ? JsonPath.get(d.json, field) : null;
  }

  /// Returns the triggering value when [m] matches this rule, else null.
  /// [previous] is the prior message on the same topic (for `changed`).
  Object? evaluate(MqttMessageRecord m, MqttMessageRecord? previous) {
    if (!enabled || m.restored || condition == AlertCondition.silent) {
      return null;
    }
    if (ignoreRetained && m.retain) return null;
    if (!TopicMatcher.matches(topicFilter, m.topic)) return null;
    final v = extract(m);
    if (condition != AlertCondition.any && v == null) return null;
    final text = _text(v);
    final hit = switch (condition) {
      AlertCondition.any => true,
      AlertCondition.changed =>
        previous != null && _text(extract(previous)) != text,
      AlertCondition.equals => _eq(v, value),
      AlertCondition.notEquals => !_eq(v, value),
      AlertCondition.contains => text.toLowerCase().contains(
        value.toLowerCase(),
      ),
      AlertCondition.above => _cmp(v, value, (a, b) => a > b),
      AlertCondition.below => _cmp(v, value, (a, b) => a < b),
      AlertCondition.silent => false,
    };
    return hit ? (v ?? '') : null;
  }

  static String _text(Object? v) => v == null ? '' : (v is String ? v : '$v');

  static bool _eq(Object? v, String expected) {
    final a = _num(v), b = double.tryParse(expected.trim());
    if (a != null && b != null) return a == b;
    return _text(v).trim().toLowerCase() == expected.trim().toLowerCase();
  }

  static bool _cmp(
    Object? v,
    String expected,
    bool Function(double, double) op,
  ) {
    final a = _num(v), b = double.tryParse(expected.trim());
    return a != null && b != null && op(a, b);
  }

  static double? _num(Object? v) {
    if (v is num) return v.toDouble();
    if (v is JsonNumber) return v.toDouble();
    if (v is bool) return v ? 1 : 0;
    if (v is String) return double.tryParse(v.trim());
    return null;
  }

  AlertRule copy() => AlertRule.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'enabled': enabled,
    'topicFilter': topicFilter,
    if (field.isNotEmpty) 'field': field,
    'condition': condition.name,
    'value': value,
    'cooldownSeconds': cooldownSeconds,
    'ignoreRetained': ignoreRetained,
    'notify': notify,
  };

  factory AlertRule.fromJson(Map<String, dynamic> j) => AlertRule(
    id: j['id'] as String?,
    name: j['name'] as String? ?? '',
    enabled: j['enabled'] as bool? ?? true,
    topicFilter: j['topicFilter'] as String? ?? '',
    field: j['field'] as String? ?? '',
    condition: AlertCondition.values.firstWhere(
      (c) => c.name == j['condition'],
      orElse: () => AlertCondition.any,
    ),
    value: j['value'] as String? ?? '',
    cooldownSeconds: (j['cooldownSeconds'] as num?)?.toInt() ?? 60,
    ignoreRetained: j['ignoreRetained'] as bool? ?? true,
    notify: j['notify'] as bool? ?? true,
  );
}

/// A fired alert.
class AlertEvent {
  AlertEvent({
    required this.rule,
    required this.topic,
    required this.value,
    required this.time,
    required this.connection,
    required this.profileId,
    this.again = false,
    String? topicLabel,
  }) : topicLabel = topicLabel ?? topic;

  final AlertRule rule;
  final String topic;

  /// The condition was already true for the message before.
  final bool again;

  /// The topic's friendly name, or the topic itself.
  final String topicLabel;
  final String value;

  /// `kitchen/temp = 31`, or `kitchen/temp: silent since 07:35:10`.
  String describe() => rule.condition == AlertCondition.silent
      ? '$topicLabel: $value'
      : '$topicLabel = $value';

  final DateTime time;

  /// Name of the connection the alert came from.
  final String connection;
  final String profileId;
  bool seen = false;
}
