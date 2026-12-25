import 'dart:math';

import '../core/formatters.dart';
import '../core/json_path.dart';
import '../core/json_text.dart';
import '../core/payload_codec.dart';
import 'mqtt_message.dart';
import '../l10n/l10n.dart';

enum TileType {
  value,
  gauge,
  toggle,
  button,
  slider,
  text,
  chart,
  image;

  String get label => switch (this) {
    value => l10n.value,
    gauge => l10n.gauge,
    toggle => l10n.switchLabel,
    button => l10n.button,
    slider => l10n.slider,
    text => l10n.textInput,
    chart => l10n.chart,
    image => l10n.image2,
  };
  String get description => switch (this) {
    value => l10n.latestValueWithTrend,
    gauge => l10n.dialBetweenMinAndMax,
    toggle => l10n.onOffStateWithASwitch,
    button => l10n.publishesAFixedPayload,
    slider => l10n.publishesANumber,
    text => l10n.typeAndSendAPayload,
    chart => l10n.historyOfANumericValue,
    image => l10n.latestPictureEGACamera,
  };

  /// Tiles that publish commands.
  bool get isControl =>
      this == toggle || this == button || this == slider || this == text;
}

/// A (topic, JSON field) pair plotted as one chart series.
class SeriesRef {
  SeriesRef({
    required this.topic,
    this.field = '',
    this.scale = 1,
    this.offset = 0,
  });
  String topic;
  String field;

  /// Display conversion: value × scale + offset.
  double scale;
  double offset;

  String get label => field.isEmpty ? topic : '$topic › $field';

  /// Numeric value of this series in [m], if any.
  double? valueOf(MqttMessageRecord m) {
    final v = DashboardTile.asNumber(DashboardTile.extractField(m, field));
    return v == null ? null : v * scale + offset;
  }

  Map<String, dynamic> toJson() => {
    'topic': topic,
    if (field.isNotEmpty) 'field': field,
    if (scale != 1) 'scale': scale,
    if (offset != 0) 'offset': offset,
  };

  factory SeriesRef.fromJson(Map<String, dynamic> j) => SeriesRef(
    topic: j['topic'] as String? ?? '',
    field: j['field'] as String? ?? '',
    scale: (j['scale'] as num?)?.toDouble() ?? 1,
    offset: (j['offset'] as num?)?.toDouble() ?? 0,
  );

  @override
  bool operator ==(Object other) =>
      other is SeriesRef && other.topic == topic && other.field == field;

  @override
  int get hashCode => Object.hash(topic, field);
}

/// A named page of dashboard tiles (e.g. "Living room", "Garage").
class DashboardPage {
  DashboardPage({String? id, required this.name})
    : id = id ?? DashboardTile.newId();
  final String id;
  String name;

  Map<String, dynamic> toJson() => {'id': id, 'name': name};

  factory DashboardPage.fromJson(Map<String, dynamic> j) =>
      DashboardPage(id: j['id'] as String?, name: j['name'] as String? ?? '');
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
    this.stateOn = '',
    this.stateOff = '',
    this.scale = 1,
    this.offset = 0,
    this.decimals,
    this.min = 0,
    this.max = 100,
    this.step = 1,
    this.qos = 0,
    this.retain = false,
    this.wide = false,
    this.confirm = false,
    this.page = '',
    this.color,
    List<SeriesRef>? series,
  }) : id = id ?? _newId(),
       series = series ?? [];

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

  /// Reported state meaning on/off when it differs from the command
  /// payloads (e.g. command `{"state":"ON"}`, state `ON`). Empty: same.
  String stateOn;
  String stateOff;

  /// Display conversion for value, gauge and chart tiles: shown value =
  /// reported × [scale] + [offset] (e.g. °C → °F, raw ADC → volts).
  double scale;
  double offset;

  /// Fixed number of decimals; null picks automatically.
  int? decimals;

  bool get convertsValues =>
      type == TileType.value ||
      type == TileType.gauge ||
      type == TileType.chart;

  bool get isConverted => convertsValues && (scale != 1 || offset != 0);

  /// Formats a (converted) number for display.
  String formatNumber(double v) => decimals == null
      ? Fmt.number(v)
      : v.toStringAsFixed(decimals!.clamp(0, 10));
  double min;
  double max;
  double step;
  int qos;
  bool retain;

  /// Spans the full dashboard width.
  bool wide;

  /// Control tiles ask "Are you sure?" before publishing.
  bool confirm;

  /// Id of the [DashboardPage] this tile is on; empty for the first page.
  String page;
  int? color;

  /// Extra series for chart tiles (compared with [topic]/[field]).
  List<SeriesRef> series;

  /// All series of a chart tile, the main one first.
  List<SeriesRef> get allSeries => [
    if (topic.isNotEmpty)
      SeriesRef(
        topic: topic,
        field: field,
        scale: convertsValues ? scale : 1,
        offset: convertsValues ? offset : 0,
      ),
    ...series,
  ];

  static final _rand = Random();
  static String newId() => _newId();

  static String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get effectiveCommandTopic =>
      commandTopic.trim().isNotEmpty ? commandTopic.trim() : topic.trim();

  String get displayTitle => title.trim().isNotEmpty
      ? title.trim()
      : (topic.isEmpty ? type.label : topic.split('/').last);

  /// The raw state value this tile displays, extracted from [m].
  Object? extract(MqttMessageRecord m) => extractField(m, field);

  /// The whole payload (empty [field]) or a JSON field of [m].
  static Object? extractField(MqttMessageRecord m, String field) {
    final d = m.decoded;
    if (field.trim().isEmpty) {
      if (d.isJson) return d.json;
      return d.text ?? PayloadCodec.toHex(m.payload);
    }
    return d.isJson ? JsonPath.get(d.json, field) : null;
  }

  /// Numeric state, if the extracted value is (or parses as) a number/bool.
  double? numeric(MqttMessageRecord m) {
    final v = asNumber(extract(m));
    if (v == null || !convertsValues) return v;
    return v * scale + offset;
  }

  static double? asNumber(Object? v) {
    if (v is num) return v.toDouble();
    if (v is JsonNumber) return v.toDouble();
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
    final on = (stateOn.isEmpty ? onPayload : stateOn).trim().toLowerCase();
    final off = (stateOff.isEmpty ? offPayload : stateOff).trim().toLowerCase();
    if (s == on) return true;
    if (s == off) return false;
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
    if (stateOn.isNotEmpty) 'stateOn': stateOn,
    if (stateOff.isNotEmpty) 'stateOff': stateOff,
    if (scale != 1) 'scale': scale,
    if (offset != 0) 'offset': offset,
    if (decimals != null) 'decimals': decimals,
    'min': min,
    'max': max,
    'step': step,
    'qos': qos,
    'retain': retain,
    'wide': wide,
    if (confirm) 'confirm': true,
    if (page.isNotEmpty) 'page': page,
    if (color != null) 'color': color,
    if (series.isNotEmpty) 'series': series.map((s) => s.toJson()).toList(),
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
    stateOn: j['stateOn'] as String? ?? '',
    stateOff: j['stateOff'] as String? ?? '',
    scale: (j['scale'] as num?)?.toDouble() ?? 1,
    offset: (j['offset'] as num?)?.toDouble() ?? 0,
    decimals: (j['decimals'] as num?)?.toInt(),
    min: (j['min'] as num?)?.toDouble() ?? 0,
    max: (j['max'] as num?)?.toDouble() ?? 100,
    step: (j['step'] as num?)?.toDouble() ?? 1,
    qos: (j['qos'] as num?)?.toInt() ?? 0,
    retain: j['retain'] as bool? ?? false,
    wide: j['wide'] as bool? ?? false,
    page: j['page'] as String? ?? '',
    confirm: j['confirm'] as bool? ?? false,
    color: (j['color'] as num?)?.toInt(),
    series: (j['series'] as List?)
        ?.map((e) => SeriesRef.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}
