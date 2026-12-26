import 'dart:typed_data';

import 'protobuf.dart';
import '../l10n/l10n.dart';

/// Parsed Sparkplug B topic: `spBv1.0/<group>/<type>/<edge>[/<device>]`.
class SparkplugTopic {
  SparkplugTopic(this.group, this.messageType, this.edgeNode, this.device);

  final String group;

  /// NBIRTH, NDEATH, DBIRTH, DDEATH, NDATA, DDATA, NCMD, DCMD, STATE.
  final String messageType;
  final String edgeNode;
  final String? device;

  static const namespace = 'spBv1.0';

  static SparkplugTopic? parse(String topic) {
    if (!topic.startsWith('$namespace/')) return null;
    final p = topic.split('/');
    if (p.length == 3 && p[1] == 'STATE') {
      return SparkplugTopic('', 'STATE', p[2], null);
    }
    if (p.length < 4 || p.length > 5) return null;
    return SparkplugTopic(p[1], p[2], p[3], p.length == 5 ? p[4] : null);
  }

  bool get isBirth => messageType == 'NBIRTH' || messageType == 'DBIRTH';
  bool get isDeath => messageType == 'NDEATH' || messageType == 'DDEATH';
  bool get isState => messageType == 'STATE';

  /// Aliases are scoped per edge node (device metrics share the node scope).
  String get aliasScope => '$group/$edgeNode';

  /// The edge node a topic or tree branch belongs to, e.g. for
  /// `spBv1.0/Plant1/NDATA/Line3` or `spBv1.0/Plant1/DDATA/Line3/Motor`:
  /// (`Plant1`, `Line3`). Null for other topics and STATE.
  static (String group, String edgeNode)? edgeNodeOf(String topic) {
    final p = topic.split('/');
    if (p.length < 4 || p[0] != namespace || p[1] == 'STATE') return null;
    if (p[1].isEmpty || p[3].isEmpty) return null;
    return (p[1], p[3]);
  }

  /// Topic for a node command (NCMD) to [edgeNode].
  static String ncmdTopic(String group, String edgeNode) =>
      '$namespace/$group/NCMD/$edgeNode';
}

/// Sparkplug B metric data types (subset relevant for display).
const sparkplugTypes = <int, String>{
  1: 'Int8',
  2: 'Int16',
  3: 'Int32',
  4: 'Int64',
  5: 'UInt8',
  6: 'UInt16',
  7: 'UInt32',
  8: 'UInt64',
  9: 'Float',
  10: 'Double',
  11: 'Boolean',
  12: 'String',
  13: 'DateTime',
  14: 'Text',
  15: 'UUID',
  16: 'DataSet',
  17: 'Bytes',
  18: 'File',
  19: 'Template',
  20: 'PropertySet',
  21: 'PropertySetList',
};

class SparkplugMetric {
  SparkplugMetric({
    this.name,
    this.alias,
    this.timestamp,
    this.datatype,
    this.value,
    this.isNull = false,
    this.isHistorical = false,
    this.isTransient = false,
  });

  String? name;
  final int? alias;
  final int? timestamp;
  final int? datatype;
  final Object? value;
  final bool isNull;
  final bool isHistorical;
  final bool isTransient;

  String get typeName =>
      datatype == null ? '?' : (sparkplugTypes[datatype] ?? 'Type$datatype');

  /// Display key: the name, or `alias:<n>` when the name is unknown.
  String get key => name ?? (alias != null ? 'alias:$alias' : '?');
}

class SparkplugPayload {
  SparkplugPayload({
    this.timestamp,
    this.seq,
    this.uuid,
    this.body,
    required this.metrics,
  });

  final int? timestamp;
  final int? seq;
  final String? uuid;
  final Uint8List? body;
  final List<SparkplugMetric> metrics;

  /// Compact JSON-friendly form used by the payload views, charts and diffs:
  /// metrics are keyed by name so they chart consistently across messages.
  Map<String, Object?> toJson() => {
    if (timestamp != null) 'timestamp': SparkplugCodec.isoOrRaw(timestamp!),
    if (seq != null) 'seq': seq,
    if (uuid != null) 'uuid': uuid,
    'metrics': {
      for (final m in metrics) m.key: m.isNull ? null : _jsonValue(m.value),
    },
    if (metrics.any((m) => m.datatype != null))
      'types': {
        for (final m in metrics)
          if (m.datatype != null) m.key: m.typeName,
      },
    if (body != null && body!.isNotEmpty) 'body': _hex(body!),
  };

  static Object? _jsonValue(Object? v) {
    if (v is Uint8List) return _hex(v);
    if (v is double && !v.isFinite) return v.toString();
    return v;
  }

  static String _hex(Uint8List b) =>
      '0x${b.map((e) => e.toRadixString(16).padLeft(2, '0')).join()}';
}

/// Remembers metric alias → name mappings announced in BIRTH messages so
/// DATA messages (which usually carry only aliases) can be shown by name.
class SparkplugAliasRegistry {
  final Map<String, Map<int, String>> _scopes = {};

  void clear() => _scopes.clear();

  /// Decodes [bytes] received on [topic], learning (if [learn]) or applying
  /// aliases.
  SparkplugPayload decode(
    SparkplugTopic topic,
    Uint8List bytes, {
    bool learn = true,
  }) {
    final p = SparkplugCodec.decode(bytes);
    if (!learn && topic.isBirth) return p;
    final scope = _scopes.putIfAbsent(topic.aliasScope, () => {});
    if (topic.messageType == 'NBIRTH') scope.clear();
    for (final m in p.metrics) {
      if (m.alias == null) continue;
      if (m.name != null && topic.isBirth) {
        scope[m.alias!] = m.name!;
      } else {
        m.name ??= scope[m.alias!];
      }
    }
    return p;
  }
}

/// Decoder / encoder for the Sparkplug B protobuf payload.
class SparkplugCodec {
  SparkplugCodec._();

  /// Throws [FormatException] for anything that isn't a valid payload
  /// (including fields with unexpected wire types).
  static SparkplugPayload decode(Uint8List bytes) {
    try {
      return _decode(bytes);
    } on FormatException {
      rethrow;
    } on Error catch (e) {
      throw FormatException(l10n.invalidSparkplugPayload(e));
    }
  }

  /// ISO time for epoch [ms], or the raw number when out of DateTime range
  /// (some nodes send µs or ns).
  static Object isoOrRaw(int ms) => ms.abs() <= 8640000000000000
      ? DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String()
      : ms;

  static SparkplugPayload _decode(Uint8List bytes) {
    int? timestamp, seq;
    String? uuid;
    Uint8List? body;
    final metrics = <SparkplugMetric>[];
    for (final f in ProtoReader(bytes).readAll()) {
      switch (f.number) {
        case 1:
          timestamp = f.asInt;
        case 2:
          metrics.add(_metric(f.asMessage));
        case 3:
          seq = f.asInt;
        case 4:
          uuid = f.asString;
        case 5:
          body = f.asBytes;
      }
    }
    return SparkplugPayload(
      timestamp: timestamp,
      seq: seq,
      uuid: uuid,
      body: body,
      metrics: metrics,
    );
  }

  static SparkplugMetric _metric(List<ProtoField> fields) {
    String? name;
    int? alias, timestamp, datatype;
    bool isNull = false, historical = false, transient = false;
    ProtoField? valueField;
    for (final f in fields) {
      switch (f.number) {
        case 1:
          name = f.asString;
        case 2:
          alias = f.asInt;
        case 3:
          timestamp = f.asInt;
        case 4:
          datatype = f.asInt;
        case 5:
          historical = f.asBool;
        case 6:
          transient = f.asBool;
        case 7:
          isNull = f.asBool;
        default:
          if (f.number >= 10 && f.number <= 19) valueField = f;
      }
    }
    return SparkplugMetric(
      name: name,
      alias: alias,
      timestamp: timestamp,
      datatype: datatype,
      value: valueField == null ? null : _value(valueField, datatype),
      isNull: isNull,
      isHistorical: historical,
      isTransient: transient,
    );
  }

  static Object? _value(ProtoField f, int? type) {
    switch (f.number) {
      case 10: // int_value (uint32)
        final v = f.asInt & 0xffffffff;
        return switch (type) {
          1 => v.toSigned(8),
          2 => v.toSigned(16),
          3 => v.toSigned(32),
          _ => v,
        };
      case 11: // long_value (uint64)
        return switch (type) {
          4 => f.asInt.toSigned(64),
          13 => isoOrRaw(f.asInt),
          _ => f.asInt,
        };
      case 12:
        return f.asFloat;
      case 13:
        return f.asDouble;
      case 14:
        return f.asBool;
      case 15:
        return f.asString;
      case 16:
        return f.asBytes;
      default:
        // DataSet, Template, extensions: show their raw structure.
        return RawProtobuf.tryDecode(f.asBytes) ?? f.asBytes;
    }
  }

  /// NCMD payload asking an edge node to republish its birth certificates.
  static Uint8List rebirthCommand({int? timestamp}) => encode(
    timestamp: timestamp ?? DateTime.now().millisecondsSinceEpoch,
    metrics: [
      SparkplugMetric(name: 'Node Control/Rebirth', datatype: 11, value: true),
    ],
  );

  /// Encodes a payload with simple metrics (used for publishing & tests).
  static Uint8List encode({
    int? timestamp,
    int? seq,
    required List<SparkplugMetric> metrics,
  }) {
    final w = ProtoWriter();
    if (timestamp != null) w.varint(1, timestamp);
    for (final m in metrics) {
      final mw = ProtoWriter();
      if (m.name != null) mw.string(1, m.name!);
      if (m.alias != null) mw.varint(2, m.alias!);
      if (m.timestamp != null) mw.varint(3, m.timestamp!);
      final v = m.value;
      final type =
          m.datatype ??
          switch (v) {
            bool() => 11,
            int() => 4,
            double() => 10,
            String() => 12,
            _ => 17,
          };
      mw.varint(4, type);
      if (m.isNull || v == null) {
        mw.boolean(7, true);
      } else {
        switch (type) {
          case 1 || 2 || 3 || 5 || 6 || 7:
            mw.varint(10, (v as int) & 0xffffffff);
          case 4 || 8 || 13:
            mw.varint(11, v as int);
          case 9:
            mw.float(12, (v as num).toDouble());
          case 10:
            mw.double_(13, (v as num).toDouble());
          case 11:
            mw.boolean(14, v as bool);
          case 12 || 14 || 15:
            mw.string(15, v as String);
          default:
            mw.bytes(16, v as List<int>);
        }
      }
      w.message(2, mw);
    }
    if (seq != null) w.varint(3, seq);
    return w.toBytes();
  }
}
