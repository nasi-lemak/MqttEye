import 'dart:math';

import '../core/json_path.dart';
import '../core/payload_codec.dart';
import 'mqtt_message.dart';

enum TileType {
  value('Value', 'Latest value with trend'),
  gauge('Gauge', 'Dial between min and max'),
  toggle('Switch', 'On/off state with a switch'),
  button('Button', 'Publishes a fixed payload'),
  slider('Slider', 'Publishes a number'),
  text('Text input', 'Type and send a payload'),
  chart('Chart', 'History of a numeric value');

  const TileType(this.label, this.description);
  final String label;
  final String description;

  /// Tiles that publish commands.
  bool get isControl =>
      this == toggle || this == button || this == slider || this == text;
}

/// A dashboard tile bound to a topic (and optionally a JSON field).
class DashboardTile {
  DashboardTile({
    String? id,
    required this.type,
    this.title = '',
    this.topic = '',
    this.field = '',
    this.unit = '',
    this.commandTopic = '',
    this.payload = '',
    this.onPayload = 'ON',
    this.offPayload = 'OFF',
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.qos = 0,
    this.retain = false,
    this.wide = false,
    this.color,
  }) : id = id ?? _newId();

  factory DashboardTile.value(String topic) => DashboardTile(
    type: TileType.value,
    title: topic.split('/').last,
    topic: topic,
  );

  final String id;
  TileType type;
  String title;

  /// Topic the tile reads its state from (may be empty for buttons).
  String topic;

  /// Optional JSON path inside the payload, e.g. `state` or `sensor.temp`.
  String field;
  String unit;

  /// Topic commands are published to; defaults to [topic] when empty.
  String commandTopic;

  /// Button payload, or template for slider/text (`{{value}}` is replaced).
  String payload;
  String onPayload;
  String offPayload;
  double min;
  double max;
  double step;
  int qos;
  bool retain;

  /// Spans the full dashboard width.
  bool wide;
  int? color;

  static final _rand = Random();
  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get effectiveCommandTopic =>
      commandTopic.trim().isNotEmpty ? commandTopic.trim() : topic.trim();

  String get displayTitle => title.trim().isNotEmpty
      ? title.trim()
      : (topic.isEmpty ? type.label : topic.split('/').last);

  /// The raw state value this tile displays, extracted from [m].
  Object? extract(MqttMessageRecord m) {
    final d = m.decoded;
    if (field.trim().isEmpty) {
      if (d.isJson) return d.json;
      return d.text ?? PayloadCodec.toHex(m.payload);
    }
    return d.isJson ? JsonPath.get(d.json, field) : null;
  }

  /// Numeric state, if the extracted value is (or parses as) a number/bool.
  double? numeric(MqttMessageRecord m) => asNumber(extract(m));

  static double? asNumber(Object? v) {
    if (v is num) return v.toDouble();
    if (v is bool) return v ? 1 : 0;
    if (v is String) {
      final t = v.trim().toLowerCase();
      if (t == 'on' || t == 'true') return 1;
      if (t == 'off' || t == 'false') return 0;
      return double.tryParse(t);
    }
    return null;
  }

  /// Whether a switch tile is on for message [m].
  bool? isOn(MqttMessageRecord m) {
    final v = extract(m);
    if (v == null) return null;
    final s = (v is String ? v : '$v').trim().toLowerCase();
    if (s == onPayload.trim().toLowerCase()) return true;
    if (s == offPayload.trim().toLowerCase()) return false;
    final n = asNumber(v);
    return n == null ? null : n != 0;
  }

  /// Renders the payload to publish for [value] (slider/text).
  String render(String value) => payload.contains('{{value}}')
      ? payload.replaceAll('{{value}}', value)
      : value;

  DashboardTile copy() => DashboardTile.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'title': title,
    'topic': topic,
    if (field.isNotEmpty) 'field': field,
    if (unit.isNotEmpty) 'unit': unit,
    if (commandTopic.isNotEmpty) 'commandTopic': commandTopic,
    if (payload.isNotEmpty) 'payload': payload,
    'onPayload': onPayload,
    'offPayload': offPayload,
    'min': min,
    'max': max,
    'step': step,
    'qos': qos,
    'retain': retain,
    'wide': wide,
    if (color != null) 'color': color,
  };

  factory DashboardTile.fromJson(Map<String, dynamic> j) => DashboardTile(
    id: j['id'] as String?,
    type: TileType.values.firstWhere(
      (t) => t.name == j['type'],
      orElse: () => TileType.value,
    ),
    title: j['title'] as String? ?? '',
    topic: j['topic'] as String? ?? '',
    field: j['field'] as String? ?? '',
    unit: j['unit'] as String? ?? '',
    commandTopic: j['commandTopic'] as String? ?? '',
    payload: j['payload'] as String? ?? '',
    onPayload: j['onPayload'] as String? ?? 'ON',
    offPayload: j['offPayload'] as String? ?? 'OFF',
    min: (j['min'] as num?)?.toDouble() ?? 0,
    max: (j['max'] as num?)?.toDouble() ?? 100,
    step: (j['step'] as num?)?.toDouble() ?? 1,
    qos: (j['qos'] as num?)?.toInt() ?? 0,
    retain: j['retain'] as bool? ?? false,
    wide: j['wide'] as bool? ?? false,
    color: (j['color'] as num?)?.toInt(),
  );
}
