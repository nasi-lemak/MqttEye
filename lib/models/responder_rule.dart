import 'dart:math';

import 'alert_rule.dart';
import '../l10n/l10n.dart';

/// "When a message like this arrives, publish that": auto-replies that make
/// the app act as a simple device or service while testing.
class ResponderRule {
  ResponderRule({
    String? id,
    this.name = '',
    this.enabled = true,
    AlertRule? when,
    this.replyTopic = '',
    this.replyPayload = '',
    this.qos = 0,
    this.retain = false,
    this.delayMs = 0,
  }) : id = id ?? _newId(),
       when =
           when ?? AlertRule(condition: AlertCondition.any, cooldownSeconds: 0);

  final String id;
  String name;
  bool enabled;

  /// Which messages trigger it: topic filter, optional JSON field and
  /// condition (the same choices as alerts).
  AlertRule when;

  /// Where to reply; may use {{topic}}, {{topic:N}}. Empty: the MQTT 5
  /// response topic of the request.
  String replyTopic;

  /// Reply payload; may use {{payload}}, {{value}}, {{field:path}},
  /// {{topic}} and the usual placeholders.
  String replyPayload;
  int qos;
  bool retain;
  int delayMs;

  static final _rand = Random();
  static String _newId() =>
      'r${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get displayName => name.trim().isNotEmpty
      ? name.trim()
      : '${when.describe()} → ${replyTopic.isEmpty ? l10n.responseTopic : replyTopic}';

  ResponderRule copy() => ResponderRule.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'enabled': enabled,
    'when': when.toJson(),
    'replyTopic': replyTopic,
    'replyPayload': replyPayload,
    if (qos != 0) 'qos': qos,
    if (retain) 'retain': true,
    if (delayMs != 0) 'delayMs': delayMs,
  };

  factory ResponderRule.fromJson(Map<String, dynamic> j) => ResponderRule(
    id: j['id'] as String?,
    name: j['name'] as String? ?? '',
    enabled: j['enabled'] as bool? ?? true,
    when: j['when'] is Map<String, dynamic>
        ? AlertRule.fromJson(j['when'] as Map<String, dynamic>)
        : null,
    replyTopic: j['replyTopic'] as String? ?? '',
    replyPayload: j['replyPayload'] as String? ?? '',
    qos: ((j['qos'] as num?)?.toInt() ?? 0).clamp(0, 2),
    retain: j['retain'] as bool? ?? false,
    delayMs: ((j['delayMs'] as num?)?.toInt() ?? 0).clamp(0, 3600000),
  );
}
