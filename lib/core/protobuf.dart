import 'dart:convert';
import 'dart:typed_data';

import 'float32.dart';

/// Protobuf wire types.
class WireType {
  WireType._();
  static const varint = 0;
  static const fixed64 = 1;
  static const lengthDelimited = 2;
  static const fixed32 = 5;
}

/// A single field read from the protobuf wire format.
class ProtoField {
  ProtoField(this.number, this.wireType, this.raw);

  final int number;
  final int wireType;

  /// `int` for varint/fixed values, `Uint8List` for length-delimited ones.
  final Object raw;

  int get asInt => raw as int;
  Uint8List get asBytes => raw as Uint8List;
  String get asString => utf8.decode(asBytes, allowMalformed: true);
  bool get asBool => asInt != 0;

  double get asFloat {
    final b = ByteData(4)..setUint32(0, asInt, Endian.little);
    return shortFloat32(b.getFloat32(0, Endian.little));
  }

  double get asDouble {
    final b = ByteData(8)..setUint64(0, asInt, Endian.little);
    return b.getFloat64(0, Endian.little);
  }

  List<ProtoField> get asMessage => ProtoReader(asBytes).readAll();
}

/// Minimal, schema-less protobuf reader.
class ProtoReader {
  ProtoReader(this._b);

  final Uint8List _b;
  int _pos = 0;

  bool get isAtEnd => _pos >= _b.length;

  int _varint() {
    var result = 0;
    var shift = 0;
    while (true) {
      if (_pos >= _b.length) throw const FormatException('Truncated varint');
      final byte = _b[_pos++];
      if (shift < 64) result |= (byte & 0x7f) << shift;
      if (byte & 0x80 == 0) return result;
      shift += 7;
      if (shift > 70) throw const FormatException('Varint too long');
    }
  }

  int _fixed(int bytes) {
    if (_pos + bytes > _b.length) {
      throw const FormatException('Truncated fixed field');
    }
    final d = ByteData.sublistView(_b, _pos, _pos + bytes);
    _pos += bytes;
    return bytes == 4
        ? d.getUint32(0, Endian.little)
        : d.getUint64(0, Endian.little);
  }

  ProtoField readField() {
    final key = _varint();
    final number = key >> 3;
    final wire = key & 7;
    if (number <= 0) throw const FormatException('Invalid field number');
    switch (wire) {
      case WireType.varint:
        return ProtoField(number, wire, _varint());
      case WireType.fixed64:
        return ProtoField(number, wire, _fixed(8));
      case WireType.fixed32:
        return ProtoField(number, wire, _fixed(4));
      case WireType.lengthDelimited:
        final len = _varint();
        if (len < 0 || len > _b.length - _pos) {
          throw const FormatException('Truncated length-delimited field');
        }
        final v = Uint8List.sublistView(_b, _pos, _pos + len);
        _pos += len;
        return ProtoField(number, wire, v);
      default:
        throw FormatException('Unsupported wire type $wire');
    }
  }

  List<ProtoField> readAll() {
    final out = <ProtoField>[];
    while (!isAtEnd) {
      out.add(readField());
    }
    return out;
  }
}

/// Minimal protobuf writer (used to build Sparkplug payloads and tests).
class ProtoWriter {
  final BytesBuilder _out = BytesBuilder(copy: false);

  void _varint(int v) {
    // Treat v as unsigned 64 bit.
    while (true) {
      final byte = v & 0x7f;
      v = v >>> 7;
      if (v == 0) {
        _out.addByte(byte);
        return;
      }
      _out.addByte(byte | 0x80);
    }
  }

  void _key(int number, int wire) => _varint((number << 3) | wire);

  void varint(int number, int value) {
    _key(number, WireType.varint);
    _varint(value);
  }

  void boolean(int number, bool value) => varint(number, value ? 1 : 0);

  void bytes(int number, List<int> value) {
    _key(number, WireType.lengthDelimited);
    _varint(value.length);
    _out.add(value);
  }

  void string(int number, String value) => bytes(number, utf8.encode(value));

  void message(int number, ProtoWriter m) => bytes(number, m.toBytes());

  void float(int number, double value) {
    _key(number, WireType.fixed32);
    final b = ByteData(4)..setFloat32(0, value, Endian.little);
    _out.add(b.buffer.asUint8List());
  }

  void double_(int number, double value) {
    _key(number, WireType.fixed64);
    final b = ByteData(8)..setFloat64(0, value, Endian.little);
    _out.add(b.buffer.asUint8List());
  }

  Uint8List toBytes() => _out.toBytes();
}

/// Decodes an arbitrary protobuf message without a schema into a JSON-like
/// structure keyed by field number. Length-delimited fields are shown as a
/// nested message, a string or hex bytes, whichever parses cleanly.
class RawProtobuf {
  RawProtobuf._();

  /// Returns null when [bytes] is not a plausible protobuf message.
  static Map<String, Object?>? tryDecode(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    try {
      final fields = ProtoReader(bytes).readAll();
      if (fields.isEmpty) return null;
      return _toMap(fields, 0);
    } on FormatException {
      return null;
    } on Error {
      // Malformed input must never escape to the UI.
      return null;
    }
  }

  static Map<String, Object?> _toMap(List<ProtoField> fields, int depth) {
    final out = <String, Object?>{};
    for (final f in fields) {
      final key = '${f.number}';
      final value = _value(f, depth);
      if (out.containsKey(key)) {
        final existing = out[key];
        out[key] = existing is _Repeated
            ? (existing..add(value))
            : _Repeated([existing, value]);
      } else {
        out[key] = value;
      }
    }
    return out.map((k, v) => MapEntry(k, v is _Repeated ? v.values : v));
  }

  static Object? _value(ProtoField f, int depth) {
    switch (f.wireType) {
      case WireType.varint:
        return f.asInt;
      case WireType.fixed32:
        final d = f.asFloat;
        return d.isFinite && d.abs() > 1e-6 && d.abs() < 1e9 ? d : f.asInt;
      case WireType.fixed64:
        final d = f.asDouble;
        return d.isFinite && d.abs() > 1e-9 && d.abs() < 1e15 ? d : f.asInt;
      default:
        final b = f.asBytes;
        if (depth < 16 && b.isNotEmpty) {
          try {
            final nested = ProtoReader(b).readAll();
            if (nested.isNotEmpty && !_looksLikeText(b)) {
              return _toMap(nested, depth + 1);
            }
          } on FormatException {
            // Not a nested message.
          }
        }
        if (_looksLikeText(b)) return utf8.decode(b);
        return '0x${b.map((e) => e.toRadixString(16).padLeft(2, '0')).join()}';
    }
  }

  static bool _looksLikeText(Uint8List b) {
    if (b.isEmpty) return true;
    try {
      final s = utf8.decode(b);
      return s.runes.every(
        (r) => r >= 0x20 || r == 0x09 || r == 0x0a || r == 0x0d,
      );
    } on FormatException {
      return false;
    }
  }
}

class _Repeated {
  _Repeated(this.values);
  final List<Object?> values;
  void add(Object? v) => values.add(v);
}
