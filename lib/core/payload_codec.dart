import 'dart:convert';
import 'dart:typed_data';

import 'binary_formats.dart';
import 'image_sniffer.dart';
import 'json_text.dart';
import 'protobuf.dart';
import 'sparkplug.dart';
import '../l10n/l10n.dart';

/// The detected shape of a payload.
enum PayloadKind { empty, json, text, binary }

/// How a payload should be rendered in the UI.
enum PayloadFormat {
  auto,
  text,
  json,
  hex,
  base64,
  protobuf,
  cbor,
  msgpack;

  String get label => switch (this) {
    auto => l10n.auto,
    text => l10n.text,
    json => 'JSON',
    hex => 'Hex',
    base64 => 'Base64',
    protobuf => 'Protobuf',
    cbor => 'CBOR',
    msgpack => 'MessagePack',
  };
}

/// How a payload typed by the user should be encoded before publishing.
enum PayloadEncoding {
  text,
  json,
  hex,
  base64,
  sparkplug;

  String get label => switch (this) {
    text => l10n.text,
    json => 'JSON',
    hex => 'Hex',
    base64 => 'Base64',
    sparkplug => 'Sparkplug B',
  };
}

/// Result of decoding a raw payload.
class DecodedPayload {
  DecodedPayload._(this.kind, this.text, this.json, [this.decoder]);

  /// A binary payload decoded by a structured decoder (e.g. Sparkplug B).
  /// [json] holds the decoded structure and [text] its compact JSON form.
  factory DecodedPayload.structured(
    String decoder,
    Map<String, Object?> json,
  ) => DecodedPayload._(PayloadKind.json, jsonEncode(json), json, decoder);

  /// A compressed payload shown as its decompressed content.
  factory DecodedPayload.unpacked(String decoder, DecodedPayload inner) =>
      DecodedPayload._(
        inner.kind,
        inner.text,
        inner.json,
        inner.decoder == null ? decoder : '$decoder · ${inner.decoder}',
      );

  final PayloadKind kind;

  /// Name of the structured decoder that produced this, or null for payloads
  /// that are plain text / JSON / binary.
  final String? decoder;

  /// True when the raw bytes are binary but were decoded into [json].
  bool get isStructured => decoder != null;

  /// UTF-8 text, or null for binary payloads.
  final String? text;

  /// Parsed JSON value when [kind] is [PayloadKind.json].
  final Object? json;

  bool get isBinary => kind == PayloadKind.binary;
  bool get isJson => kind == PayloadKind.json;
  bool get isEmpty => kind == PayloadKind.empty;

  static final _jsonStart = RegExp(r'^\s*(\{\s*["}]|\[\s*[\[{"])');

  /// Starts like JSON but can't be read as such, e.g. because it was cut off.
  bool get isBrokenJson =>
      kind == PayloadKind.text && _jsonStart.hasMatch(text ?? '');
}

class PayloadCodec {
  PayloadCodec._();

  static const _jsonStartChars = '{["-0123456789tfn';

  static DecodedPayload decode(Uint8List bytes, {bool unpack = true}) {
    if (bytes.isEmpty) return DecodedPayload._(PayloadKind.empty, '', null);

    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      return _binary(bytes, unpack);
    }
    if (_looksBinary(text)) return _binary(bytes, unpack);

    final trimmed = text.trimLeft();
    if (trimmed.isNotEmpty && _jsonStartChars.contains(trimmed[0])) {
      try {
        final value = JsonText.decode(text);
        return DecodedPayload._(PayloadKind.json, text, value);
      } on FormatException {
        // Not JSON, fall through to text.
      }
    }
    return DecodedPayload._(PayloadKind.text, text, null);
  }

  /// Binary payloads: try gzip/zlib, then MessagePack and CBOR maps.
  static DecodedPayload _binary(Uint8List bytes, bool unpack) {
    if (unpack) {
      final kind = Compression.kind(bytes);
      if (kind != null) {
        // Decoding runs for every message on the UI thread and the result
        // is kept with the message: only unpack modest payloads.
        final inner = Compression.tryDecompress(bytes, maxBytes: 1 << 20);
        if (inner != null) {
          final d = decode(inner, unpack: false);
          if (!d.isBinary) return DecodedPayload.unpacked(kind, d);
        }
      }
    }
    final first = bytes[0];
    // MessagePack maps: fixmap, map16, map32.
    if ((first >= 0x80 && first <= 0x8f) || first == 0xde || first == 0xdf) {
      if (MsgPack.tryDecode(bytes) case final Map<String, Object?> m) {
        return DecodedPayload.structured('MessagePack', m);
      }
    }
    // CBOR maps (definite, indefinite) or the self-describe tag.
    if ((first >= 0xa0 && first <= 0xbb) ||
        first == 0xbf ||
        (first == 0xd9 && bytes.length > 2 && bytes[1] == 0xd9)) {
      if (Cbor.tryDecode(bytes) case final Map<String, Object?> m) {
        return DecodedPayload.structured('CBOR', m);
      }
    }
    return DecodedPayload._(PayloadKind.binary, null, null);
  }

  static bool _looksBinary(String s) {
    var control = 0;
    for (final c in s.codeUnits) {
      if (c == 0) return true;
      if (c < 0x20 && c != 0x09 && c != 0x0A && c != 0x0D) control++;
    }
    return control > 0 && control * 10 > s.length;
  }

  static const _encoder = JsonEncoder.withIndent('  ');

  static String prettyJson(Object? value) => _encoder.convert(value);

  /// The JSON of [d] over several lines, with its numbers as received.
  static String prettyJsonOf(DecodedPayload d) => JsonText.pretty(d.text!);

  static String toBase64(Uint8List bytes) => base64Encode(bytes);

  static String toHex(Uint8List bytes, {String separator = ' '}) =>
      bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join(separator);

  /// Classic hex dump: offset, 16 hex bytes, ASCII column.
  static String hexDump(Uint8List bytes, {int maxBytes = 64 * 1024}) {
    final sb = StringBuffer();
    final len = bytes.length > maxBytes ? maxBytes : bytes.length;
    for (var off = 0; off < len; off += 16) {
      sb.write(off.toRadixString(16).padLeft(8, '0'));
      sb.write('  ');
      final ascii = StringBuffer();
      for (var i = 0; i < 16; i++) {
        final idx = off + i;
        if (idx < len) {
          final b = bytes[idx];
          sb.write(b.toRadixString(16).padLeft(2, '0'));
          ascii.write(b >= 0x20 && b < 0x7f ? String.fromCharCode(b) : '.');
        } else {
          sb.write('  ');
        }
        sb.write(i == 7 ? '  ' : ' ');
      }
      sb.write(' |');
      sb.write(ascii);
      sb.writeln('|');
    }
    if (bytes.length > len) {
      sb.writeln(l10n.moreBytes(bytes.length - len));
    }
    return sb.toString();
  }

  /// Renders [bytes] in the requested [format]. Falls back gracefully when a
  /// format does not apply (e.g. JSON for binary data).
  static String render(
    Uint8List bytes,
    PayloadFormat format, {
    DecodedPayload? decoded,
  }) {
    final d = decoded ?? decode(bytes);
    switch (format) {
      case PayloadFormat.auto:
        if (d.isJson) return prettyJsonOf(d);
        if (d.isBinary) return hexDump(bytes);
        return d.text ?? '';
      case PayloadFormat.text:
        return d.text ?? utf8.decode(bytes, allowMalformed: true);
      case PayloadFormat.json:
        if (d.isJson) return prettyJsonOf(d);
        return d.text ?? hexDump(bytes);
      case PayloadFormat.hex:
        return hexDump(bytes);
      case PayloadFormat.base64:
        return toBase64(bytes);
      case PayloadFormat.protobuf:
        final p = RawProtobuf.tryDecode(bytes);
        return p == null ? l10n.notAValidProtobufMessage : prettyJson(p);
      case PayloadFormat.cbor:
        final c = Cbor.tryDecode(bytes);
        return c == null ? l10n.notValidCbor : prettyJson(c);
      case PayloadFormat.msgpack:
        final m = MsgPack.tryDecode(bytes);
        return m == null ? l10n.notValidMessagepack : prettyJson(m);
    }
  }

  /// Returns the protobuf field tree for [bytes], or null if it isn't one.
  static Map<String, Object?>? protobufFields(Uint8List bytes) =>
      RawProtobuf.tryDecode(bytes);

  static final _bookkeeping = RegExp(
    r'^(timestamp|time|ts|t|date|datetime|seq|sequence|bdseq|uuid|id|msg_?id|'
    r'last_?seen)$',
    caseSensitive: false,
  );

  /// The fields of a JSON object with short values, for a list; null for
  /// everything else. What was measured comes first, timestamps and sequence
  /// numbers last.
  static List<(String, String)>? fields(DecodedPayload d, {int limit = 12}) {
    if (!d.isJson || (d.text?.length ?? 0) >= 16 * 1024) return null;
    var json = d.json;
    if (json is! Map || json.isEmpty) return null;
    if (d.decoder == 'Sparkplug B' && json['metrics'] is Map) {
      final metrics = json['metrics'] as Map;
      if (metrics.isNotEmpty) json = metrics;
    }
    final all = _leaves(json).toList();
    return [
      for (final e in [
        ...all.where((e) => !_bookkeeping.hasMatch(e.key)),
        ...all.where((e) => _bookkeeping.hasMatch(e.key)),
      ].take(limit))
        (e.key, _short(e.value)),
    ];
  }

  /// `{"Time": …, "ENERGY": {"Power": 156}}` is about the power: groups are
  /// opened one level, and named only where there are several to tell apart.
  static Iterable<MapEntry<String, Object?>> _leaves(Map json) sync* {
    final groups = json.values.where((v) => v is Map && v.isNotEmpty).length;
    for (final e in json.entries) {
      final v = e.value;
      if (v is! Map || v.isEmpty) {
        yield MapEntry('${e.key}', v);
        continue;
      }
      for (final inner in v.entries) {
        yield MapEntry(
          groups == 1 && !json.containsKey(inner.key)
              ? '${inner.key}'
              : '${e.key}.${inner.key}',
          inner.value,
        );
      }
    }
  }

  static String _short(Object? v) {
    String cut(String s) => s.length > 40 ? '${s.substring(0, 40)}…' : s;
    return switch (v) {
      null => 'null',
      '' => '""',
      String() => cut(v.replaceAll(RegExp(r'\s+'), ' ')),
      List() when v.isEmpty => '[]',
      List() when v.length <= 4 && v.every((e) => e is! Map && e is! List) =>
        cut('[${v.map(_short).join(' ')}]'),
      // How many there are; opening the message shows them.
      List() => '[${v.length}]',
      Map() when v.isEmpty => '{}',
      Map()
          when v.length <= 3 && v.values.every((e) => e is num || e is bool) =>
        cut('{${v.entries.map((e) => '${e.key} ${e.value}').join(' ')}}'),
      Map() => '{${v.length}}',
      _ => '$v',
    };
  }

  /// Like [preview], for a single line in a list: what was measured comes
  /// first, timestamps and sequence numbers last.
  static String summary(
    DecodedPayload d,
    Uint8List bytes, {
    int maxLength = 120,
  }) {
    final json = d.isJson && (d.text?.length ?? 0) < 16 * 1024 ? d.json : null;
    if (json is Map) {
      final metrics = json['metrics'];
      if (d.decoder == 'Sparkplug B' && metrics is Map && metrics.isNotEmpty) {
        final s = metrics.entries
            .map((e) => '${e.key}: ${jsonEncode(e.value)}')
            .join(', ');
        return s.length > maxLength ? '${s.substring(0, maxLength)}…' : s;
      }
      if (json.length > 1 && _bookkeeping.hasMatch('${json.keys.first}')) {
        final s = jsonEncode({
          for (final e in json.entries)
            if (!_bookkeeping.hasMatch('${e.key}')) e.key: e.value,
          for (final e in json.entries)
            if (_bookkeeping.hasMatch('${e.key}')) e.key: e.value,
        });
        return s.length > maxLength ? '${s.substring(0, maxLength)}…' : s;
      }
    }
    return preview(d, bytes, maxLength: maxLength);
  }

  /// Single line preview for lists.
  static String preview(
    DecodedPayload d,
    Uint8List bytes, {
    int maxLength = 120,
  }) {
    String s;
    switch (d.kind) {
      case PayloadKind.empty:
        return '';
      case PayloadKind.binary:
        if (ImageSniffer.format(bytes) case final f?) {
          return l10n.image(f, formatBytes(bytes.length));
        }
        final shown = bytes.length > 24 ? bytes.sublist(0, 24) : bytes;
        s =
            '0x${toHex(shown, separator: '')}'
            '${bytes.length > 24 ? '…' : ''}';
        return s;
      case PayloadKind.json:
      case PayloadKind.text:
        s = d.text!.replaceAll(RegExp(r'\s+'), ' ').trim();
    }
    if (s.length > maxLength) s = '${s.substring(0, maxLength)}…';
    return s;
  }

  /// Encodes user input for publishing. Throws [FormatException] with a
  /// user-facing message when the input is invalid for [encoding].
  static Uint8List encode(String input, PayloadEncoding encoding) {
    switch (encoding) {
      case PayloadEncoding.text:
        return Uint8List.fromList(utf8.encode(input));
      case PayloadEncoding.json:
        if (input.trim().isEmpty) return Uint8List(0);
        try {
          jsonDecode(input);
        } on FormatException catch (e) {
          throw FormatException(l10n.invalidJson(e.message));
        }
        return Uint8List.fromList(utf8.encode(input));
      case PayloadEncoding.hex:
        final clean = input.replaceAll(RegExp(r'(0x)|[\s,:]'), '');
        if (clean.length.isOdd || !RegExp(r'^[0-9a-fA-F]*$').hasMatch(clean)) {
          throw FormatException(l10n.invalidHexString);
        }
        final out = Uint8List(clean.length ~/ 2);
        for (var i = 0; i < out.length; i++) {
          out[i] = int.parse(clean.substring(i * 2, i * 2 + 2), radix: 16);
        }
        return out;
      case PayloadEncoding.sparkplug:
        return _encodeSparkplug(input);
      case PayloadEncoding.base64:
        try {
          return base64Decode(input.replaceAll(RegExp(r'\s'), ''));
        } on FormatException {
          throw FormatException(l10n.invalidBase64String);
        }
    }
  }

  /// Builds a Sparkplug B payload from JSON such as
  /// `{"seq": 0, "metrics": {"Temperature": 21.5, "Node Control/Rebirth": true}}`.
  /// Metric types are inferred (bool, Int64, Double, String); `timestamp`
  /// defaults to now.
  static Uint8List _encodeSparkplug(String input) {
    Object? v;
    try {
      v = jsonDecode(input);
    } on FormatException catch (e) {
      throw FormatException(l10n.invalidJson(e.message));
    }
    if (v is! Map || v['metrics'] is! Map) {
      throw FormatException(
        l10n.expected(r'{"metrics": {"name": value, ...}, "seq": 0}'),
      );
    }
    final metrics = <SparkplugMetric>[];
    (v['metrics'] as Map).forEach((name, value) {
      if (value is Map || value is List) {
        throw FormatException(l10n.metricMustBeANumberBool(name));
      }
      metrics.add(
        SparkplugMetric(name: '$name', value: value, isNull: value == null),
      );
    });
    final ts = v['timestamp'];
    final seq = v['seq'];
    if (seq != null && seq is! num) {
      throw FormatException(l10n.seqMustBeANumber);
    }
    return SparkplugCodec.encode(
      timestamp: ts is int ? ts : DateTime.now().millisecondsSinceEpoch,
      seq: (seq as num?)?.toInt(),
      metrics: metrics,
    );
  }

  /// Extracts plottable numeric values from a payload.
  ///
  /// A bare number (or boolean) yields a single series under the key `''`.
  /// JSON objects and arrays are flattened into dotted paths such as
  /// `sensor.temperature` or `values[0]`.
  static Map<String, double> numericFields(DecodedPayload d) {
    final out = <String, double>{};
    if (d.isJson) {
      _flattenNumeric(d.json, '', out, 0);
    } else if (d.kind == PayloadKind.text) {
      final v = double.tryParse(d.text!.trim());
      if (v != null && v.isFinite) out[''] = v;
      final t = d.text!.trim().toLowerCase();
      if (t == 'on' || t == 'true') out[''] = 1;
      if (t == 'off' || t == 'false') out[''] = 0;
    }
    return out;
  }

  static void _flattenNumeric(
    Object? v,
    String path,
    Map<String, double> out,
    int depth,
  ) {
    if (depth > 8 || out.length > 64) return;
    if (v is JsonNumber) {
      out[path] = v.toDouble();
    } else if (v is num) {
      if (v.isFinite) out[path] = v.toDouble();
    } else if (v is bool) {
      out[path] = v ? 1 : 0;
    } else if (v is String) {
      final n = double.tryParse(v);
      if (n != null && n.isFinite) out[path] = n;
    } else if (v is Map) {
      v.forEach((k, val) {
        _flattenNumeric(val, path.isEmpty ? '$k' : '$path.$k', out, depth + 1);
      });
    } else if (v is List) {
      for (var i = 0; i < v.length && i < 32; i++) {
        _flattenNumeric(v[i], '$path[$i]', out, depth + 1);
      }
    }
  }

  static String formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }
}
