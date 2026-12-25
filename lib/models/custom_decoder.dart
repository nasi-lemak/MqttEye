import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../core/json_path.dart';
import '../core/topic_matcher.dart';
import 'mqtt_message.dart';
import '../l10n/l10n.dart';

enum DecoderKind {
  binary,
  delimited,
  regex,
  keyValue;

  String get label => switch (this) {
    binary => l10n.binaryStruct,
    delimited => l10n.delimitedText,
    regex => l10n.regularExpression,
    keyValue => l10n.keyValue,
  };
  String get description => switch (this) {
    binary => l10n.fixedLayoutOfIntegersFloatsSensors,
    delimited => l10n.eG2345OkSplit,
    regex => l10n.namedGroupsBecomeFields,
    keyValue => l10n.eGTemp21Hum40,
  };
}

/// Where the bytes for a binary decoder come from.
enum BinarySource {
  payload,
  payloadHex,
  payloadBase64,
  jsonBase64,
  jsonHex;

  String get label => switch (this) {
    payload => l10n.rawPayloadBytes,
    payloadHex => l10n.payloadIsHexText,
    payloadBase64 => l10n.payloadIsBase64Text,
    jsonBase64 => l10n.base64InAJsonField,
    jsonHex => l10n.hexInAJsonField,
  };
  bool get fromJson => this == jsonBase64 || this == jsonHex;
}

enum FieldType {
  u8(1),
  i8(1),
  u16(2),
  i16(2),
  u32(4),
  i32(4),
  u64(8),
  i64(8),
  f32(4),
  f64(8),
  boolean(1),
  skip(0),
  hex(0),
  ascii(0);

  const FieldType(this.size);

  /// Fixed size in bytes; 0 means the field's [StructField.length] is used.
  final int size;
  bool get isNumeric => index <= FieldType.f64.index;
}

class StructField {
  StructField({
    required this.name,
    this.type = FieldType.u8,
    this.length = 1,
    this.scale = 1,
    this.offset = 0,
  });

  String name;
  FieldType type;

  /// Byte count for skip/hex/ascii fields.
  int length;

  /// value = raw * scale + offset (numeric fields only).
  double scale;
  double offset;

  int get byteSize => type.size == 0 ? max(0, length) : type.size;

  Map<String, dynamic> toJson() => {
    'name': name,
    'type': type.name,
    if (type.size == 0) 'length': length,
    if (scale != 1) 'scale': scale,
    if (offset != 0) 'offset': offset,
  };

  factory StructField.fromJson(Map<String, dynamic> j) => StructField(
    name: j['name'] as String? ?? '',
    type: FieldType.values.firstWhere(
      (t) => t.name == j['type'],
      orElse: () => FieldType.u8,
    ),
    length: (j['length'] as num?)?.toInt() ?? 1,
    scale: (j['scale'] as num?)?.toDouble() ?? 1,
    offset: (j['offset'] as num?)?.toDouble() ?? 0,
  );
}

/// A user-defined payload decoder applied to matching topics.
class CustomDecoder {
  CustomDecoder({
    String? id,
    this.name = '',
    this.enabled = true,
    this.topicFilter = '#',
    this.kind = DecoderKind.binary,
    this.source = BinarySource.payload,
    this.sourceField = '',
    this.littleEndian = false,
    List<StructField>? fields,
    this.delimiter = ',',
    this.names = '',
    this.pattern = '',
    this.pairSeparator = ';',
    this.kvSeparator = '=',
  }) : id = id ?? _newId(),
       fields = fields ?? [];

  final String id;
  String name;
  bool enabled;
  String topicFilter;
  DecoderKind kind;

  // Binary
  BinarySource source;
  String sourceField;
  bool littleEndian;
  List<StructField> fields;

  // Delimited
  String delimiter;

  /// Comma separated field names for delimited text.
  String names;

  // Regex
  String pattern;

  // Key/value
  String pairSeparator;
  String kvSeparator;

  static final _rand = Random();
  static String _newId() =>
      'd${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}${_rand.nextInt(1 << 20).toRadixString(36)}';

  String get displayName => name.trim().isNotEmpty
      ? name.trim()
      : l10n.onLabel(kind.label, topicFilter);

  bool matches(String topic) =>
      enabled && TopicMatcher.matches(topicFilter, topic);

  /// Decodes [m] or returns null when the payload doesn't fit.
  Map<String, Object?>? decode(MqttMessageRecord m) {
    try {
      return switch (kind) {
        DecoderKind.binary => _binary(m),
        DecoderKind.delimited => _delimited(_text(m)),
        DecoderKind.regex => _regex(_text(m)),
        DecoderKind.keyValue => _keyValue(_text(m)),
      };
    } on FormatException {
      return null;
    } on RangeError {
      return null;
    }
  }

  static String _text(MqttMessageRecord m) =>
      utf8.decode(m.payload, allowMalformed: true).trim();

  static Object _auto(String s) {
    final t = s.trim();
    final n = num.tryParse(t);
    if (n != null) return n;
    if (t == 'true') return true;
    if (t == 'false') return false;
    return t;
  }

  Uint8List? _bytes(MqttMessageRecord m) {
    switch (source) {
      case BinarySource.payload:
        return m.payload;
      case BinarySource.payloadHex:
        return _fromHex(_text(m));
      case BinarySource.payloadBase64:
        return base64Decode(_text(m).replaceAll(RegExp(r'\s'), ''));
      case BinarySource.jsonBase64:
      case BinarySource.jsonHex:
        final d = m.decoded;
        if (!d.isJson) return null;
        final v = JsonPath.get(d.json, sourceField);
        if (v is! String) return null;
        return source == BinarySource.jsonHex
            ? _fromHex(v)
            : base64Decode(v.replaceAll(RegExp(r'\s'), ''));
    }
  }

  static Uint8List _fromHex(String s) {
    final clean = s.replaceAll(RegExp(r'(0x)|[\s,:]'), '');
    if (clean.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(clean)) {
      throw FormatException(l10n.invalidHex);
    }
    return Uint8List.fromList([
      for (var i = 0; i < clean.length; i += 2)
        int.parse(clean.substring(i, i + 2), radix: 16),
    ]);
  }

  Map<String, Object?>? _binary(MqttMessageRecord m) {
    final b = _bytes(m);
    if (b == null || fields.isEmpty) return null;
    final needed = fields.fold<int>(0, (a, f) => a + f.byteSize);
    if (b.length < needed) return null;
    final data = ByteData.sublistView(b);
    final e = littleEndian ? Endian.little : Endian.big;
    final out = <String, Object?>{};
    var o = 0;
    for (final f in fields) {
      final size = f.byteSize;
      Object? v;
      switch (f.type) {
        case FieldType.u8:
          v = data.getUint8(o);
        case FieldType.i8:
          v = data.getInt8(o);
        case FieldType.u16:
          v = data.getUint16(o, e);
        case FieldType.i16:
          v = data.getInt16(o, e);
        case FieldType.u32:
          v = data.getUint32(o, e);
        case FieldType.i32:
          v = data.getInt32(o, e);
        case FieldType.u64:
          v = data.getUint64(o, e);
        case FieldType.i64:
          v = data.getInt64(o, e);
        case FieldType.f32:
          v = data.getFloat32(o, e);
        case FieldType.f64:
          v = data.getFloat64(o, e);
        case FieldType.boolean:
          v = data.getUint8(o) != 0;
        case FieldType.skip:
          v = null;
        case FieldType.hex:
          v = b
              .sublist(o, o + size)
              .map((x) => x.toRadixString(16).padLeft(2, '0'))
              .join();
        case FieldType.ascii:
          v = String.fromCharCodes(b.sublist(o, o + size).where((c) => c != 0));
      }
      o += size;
      if (f.type == FieldType.skip || f.name.trim().isEmpty) continue;
      if (f.type.isNumeric && (f.scale != 1 || f.offset != 0)) {
        final scaled = (v as num) * f.scale + f.offset;
        v = double.parse(scaled.toStringAsPrecision(12));
      } else if (v is double) {
        v = double.parse(v.toStringAsPrecision(7));
      }
      out[f.name.trim()] = v;
    }
    if (b.length > o) out['_rest'] = b.length - o;
    return out;
  }

  Map<String, Object?>? _delimited(String text) {
    if (text.isEmpty || delimiter.isEmpty) return null;
    final parts = text.split(delimiter);
    final keys = names.split(',').map((s) => s.trim()).toList();
    return {
      for (var i = 0; i < parts.length; i++)
        (i < keys.length && keys[i].isNotEmpty ? keys[i] : 'field${i + 1}'):
            _auto(parts[i]),
    };
  }

  Map<String, Object?>? _regex(String text) {
    if (pattern.isEmpty) return null;
    final re = RegExp(pattern);
    final m = re.firstMatch(text);
    if (m == null) return null;
    final out = <String, Object?>{
      for (final n in m.groupNames)
        n: m.namedGroup(n) == null ? null : _auto(m.namedGroup(n)!),
    };
    if (out.isEmpty) {
      for (var i = 1; i <= m.groupCount; i++) {
        out['group$i'] = m.group(i) == null ? null : _auto(m.group(i)!);
      }
    }
    return out.isEmpty ? null : out;
  }

  Map<String, Object?>? _keyValue(String text) {
    if (pairSeparator.isEmpty || kvSeparator.isEmpty) return null;
    final out = <String, Object?>{};
    for (final pair in text.split(pairSeparator)) {
      final i = pair.indexOf(kvSeparator);
      if (i <= 0) continue;
      out[pair.substring(0, i).trim()] = _auto(
        pair.substring(i + kvSeparator.length),
      );
    }
    return out.isEmpty ? null : out;
  }

  CustomDecoder copy() => CustomDecoder.fromJson(toJson());

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'enabled': enabled,
    'topicFilter': topicFilter,
    'kind': kind.name,
    'source': source.name,
    if (sourceField.isNotEmpty) 'sourceField': sourceField,
    'littleEndian': littleEndian,
    if (fields.isNotEmpty) 'fields': fields.map((f) => f.toJson()).toList(),
    'delimiter': delimiter,
    if (names.isNotEmpty) 'names': names,
    if (pattern.isNotEmpty) 'pattern': pattern,
    'pairSeparator': pairSeparator,
    'kvSeparator': kvSeparator,
  };

  factory CustomDecoder.fromJson(Map<String, dynamic> j) => CustomDecoder(
    id: j['id'] as String?,
    name: j['name'] as String? ?? '',
    enabled: j['enabled'] as bool? ?? true,
    topicFilter: j['topicFilter'] as String? ?? '#',
    kind: DecoderKind.values.firstWhere(
      (k) => k.name == j['kind'],
      orElse: () => DecoderKind.binary,
    ),
    source: BinarySource.values.firstWhere(
      (k) => k.name == j['source'],
      orElse: () => BinarySource.payload,
    ),
    sourceField: j['sourceField'] as String? ?? '',
    littleEndian: j['littleEndian'] as bool? ?? false,
    fields: (j['fields'] as List?)
        ?.map((e) => StructField.fromJson(e as Map<String, dynamic>))
        .toList(),
    delimiter: j['delimiter'] as String? ?? ',',
    names: j['names'] as String? ?? '',
    pattern: j['pattern'] as String? ?? '',
    pairSeparator: j['pairSeparator'] as String? ?? ';',
    kvSeparator: j['kvSeparator'] as String? ?? '=',
  );
}
