import 'dart:convert';
import 'dart:io' show gzip, zlib;
import 'dart:typed_data';

import 'float32.dart';

/// Thrown when bytes are not valid in the format being decoded.
class _Invalid implements Exception {
  const _Invalid();
}

/// Shared reader for the binary decoders.
class _Reader {
  _Reader(this.b) : v = ByteData.sublistView(b);
  final Uint8List b;
  final ByteData v;
  int i = 0;
  int depth = 0;

  int u8() {
    if (i >= b.length) throw const _Invalid();
    return b[i++];
  }

  void need(int n) {
    if (n < 0 || i + n > b.length) throw const _Invalid();
  }

  int u16() {
    need(2);
    final r = v.getUint16(i);
    i += 2;
    return r;
  }

  int u32() {
    need(4);
    final r = v.getUint32(i);
    i += 4;
    return r;
  }

  int u64() {
    need(8);
    final r = v.getUint64(i);
    i += 8;
    return r;
  }

  Uint8List bytes(int n) {
    need(n);
    final r = Uint8List.sublistView(b, i, i + n);
    i += n;
    return r;
  }

  String str(int n) {
    try {
      return utf8.decode(bytes(n));
    } on FormatException {
      throw const _Invalid();
    }
  }

  void enter() {
    if (++depth > 64) throw const _Invalid();
  }
}

/// Makes decoded values JSON friendly: byte strings become `base64:…`,
/// map keys become strings, NaN/Infinity become strings.
Object? _jsonSafe(Object? v) => switch (v) {
  Uint8List b => 'base64:${base64Encode(b)}',
  double d when !d.isFinite => '$d',
  Map m => {
    for (final e in m.entries) '${_jsonSafe(e.key)}': _jsonSafe(e.value),
  },
  List l => [for (final e in l) _jsonSafe(e)],
  _ => v,
};

/// Minimal CBOR (RFC 8949) decoder for viewing payloads.
class Cbor {
  Cbor._();

  /// The decoded value, or null when [bytes] are not exactly one CBOR item.
  static Object? tryDecode(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    final r = _Reader(bytes);
    try {
      final v = _item(r);
      if (r.i != bytes.length) return null;
      return _jsonSafe(v);
    } on _Invalid {
      return null;
    }
  }

  static const _break = Object();

  static int _arg(_Reader r, int info) {
    if (info < 24) return info;
    return switch (info) {
      24 => r.u8(),
      25 => r.u16(),
      26 => r.u32(),
      27 => r.u64(),
      _ => throw const _Invalid(),
    };
  }

  /// One data item. A break code (0xff) is only valid where an
  /// indefinite-length container expects it, i.e. when [allowBreak] is set.
  /// Every level of nesting (containers, tags, string chunks) counts toward
  /// the depth limit so hostile input can't overflow the stack.
  static Object? _item(_Reader r, {bool allowBreak = false}) {
    r.enter();
    final v = _value(r);
    r.depth--;
    if (identical(v, _break) && !allowBreak) throw const _Invalid();
    return v;
  }

  static Object? _value(_Reader r) {
    final ib = r.u8();
    final major = ib >> 5, info = ib & 0x1f;
    switch (major) {
      case 0:
        final v = _arg(r, info);
        // Above 2^63 the 64-bit read wraps negative; show the exact value.
        return v < 0 ? BigInt.from(v).toUnsigned(64).toString() : v;
      case 1:
        final v = _arg(r, info);
        return v < 0
            ? (-BigInt.one - BigInt.from(v).toUnsigned(64)).toString()
            : -1 - v;
      case 2 || 3:
        if (info == 31) {
          final parts = BytesBuilder();
          while (true) {
            final p = _item(r, allowBreak: true);
            if (identical(p, _break)) break;
            if (major == 2 && p is Uint8List) {
              parts.add(p);
            } else if (major == 3 && p is String) {
              parts.add(utf8.encode(p));
            } else {
              throw const _Invalid();
            }
          }
          final all = parts.takeBytes();
          return major == 2 ? all : utf8.decode(all, allowMalformed: true);
        }
        final n = _arg(r, info);
        return major == 2 ? Uint8List.fromList(r.bytes(n)) : r.str(n);
      case 4:
        final out = <Object?>[];
        if (info == 31) {
          while (true) {
            final e = _item(r, allowBreak: true);
            if (identical(e, _break)) break;
            out.add(e);
          }
        } else {
          final n = _arg(r, info);
          if (n < 0 || n > r.b.length) throw const _Invalid();
          for (var k = 0; k < n; k++) {
            out.add(_item(r));
          }
        }
        return out;
      case 5:
        final out = <Object?, Object?>{};
        if (info == 31) {
          while (true) {
            final k = _item(r, allowBreak: true);
            if (identical(k, _break)) break;
            out[k] = _item(r);
          }
        } else {
          final n = _arg(r, info);
          if (n < 0 || n > r.b.length) throw const _Invalid();
          for (var k = 0; k < n; k++) {
            final key = _item(r);
            out[key] = _item(r);
          }
        }
        return out;
      case 6:
        _arg(r, info); // tag: show the tagged value as is
        return _item(r);
      default: // 7: simple values and floats
        switch (info) {
          case 20:
            return false;
          case 21:
            return true;
          case 22 || 23:
            return null;
          case 25:
            return _half(r.u16());
          case 26:
            r.need(4);
            final f = shortFloat32(r.v.getFloat32(r.i));
            r.i += 4;
            return f;
          case 27:
            r.need(8);
            final d = r.v.getFloat64(r.i);
            r.i += 8;
            return d;
          case 31:
            return _break;
          default:
            if (info < 24) return 'simple($info)';
            if (info == 24) return 'simple(${r.u8()})';
            throw const _Invalid();
        }
    }
  }

  static double _half(int h) {
    final exp = (h >> 10) & 0x1f, mant = h & 0x3ff;
    final sign = (h & 0x8000) != 0 ? -1.0 : 1.0;
    if (exp == 0) return sign * mant * 5.960464477539063e-8;
    if (exp == 31) return mant == 0 ? sign * double.infinity : double.nan;
    return sign * (1 + mant / 1024) * _pow2(exp - 15);
  }

  static double _pow2(int e) {
    var r = 1.0;
    for (var k = 0; k < e.abs(); k++) {
      r *= 2;
    }
    return e < 0 ? 1 / r : r;
  }
}

/// Minimal MessagePack decoder for viewing payloads.
class MsgPack {
  MsgPack._();

  static Object? tryDecode(Uint8List bytes) {
    if (bytes.isEmpty) return null;
    final r = _Reader(bytes);
    try {
      final v = _item(r);
      if (r.i != bytes.length) return null;
      return _jsonSafe(v);
    } on _Invalid {
      return null;
    }
  }

  static Object? _item(_Reader r) {
    final t = r.u8();
    if (t <= 0x7f) return t;
    if (t >= 0xe0) return t - 0x100;
    if (t >= 0x80 && t <= 0x8f) return _map(r, t & 0x0f);
    if (t >= 0x90 && t <= 0x9f) return _array(r, t & 0x0f);
    if (t >= 0xa0 && t <= 0xbf) return r.str(t & 0x1f);
    switch (t) {
      case 0xc0:
        return null;
      case 0xc2:
        return false;
      case 0xc3:
        return true;
      case 0xc4:
        return Uint8List.fromList(r.bytes(r.u8()));
      case 0xc5:
        return Uint8List.fromList(r.bytes(r.u16()));
      case 0xc6:
        return Uint8List.fromList(r.bytes(r.u32()));
      case 0xca:
        r.need(4);
        final f = shortFloat32(r.v.getFloat32(r.i));
        r.i += 4;
        return f;
      case 0xcb:
        r.need(8);
        final d = r.v.getFloat64(r.i);
        r.i += 8;
        return d;
      case 0xcc:
        return r.u8();
      case 0xcd:
        return r.u16();
      case 0xce:
        return r.u32();
      case 0xcf:
        final v = r.u64();
        return v < 0 ? BigInt.from(v).toUnsigned(64).toString() : v;
      case 0xd0:
        return r.u8().toSigned(8);
      case 0xd1:
        return r.u16().toSigned(16);
      case 0xd2:
        return r.u32().toSigned(32);
      case 0xd3:
        return r.u64();
      case 0xd9:
        return r.str(r.u8());
      case 0xda:
        return r.str(r.u16());
      case 0xdb:
        return r.str(r.u32());
      case 0xdc:
        return _array(r, r.u16());
      case 0xdd:
        return _array(r, r.u32());
      case 0xde:
        return _map(r, r.u16());
      case 0xdf:
        return _map(r, r.u32());
      // Extension types: show type and data.
      case 0xd4 || 0xd5 || 0xd6 || 0xd7 || 0xd8:
        final n = const {0xd4: 1, 0xd5: 2, 0xd6: 4, 0xd7: 8, 0xd8: 16}[t]!;
        return _ext(r, n);
      case 0xc7:
        return _ext(r, r.u8());
      case 0xc8:
        return _ext(r, r.u16());
      case 0xc9:
        return _ext(r, r.u32());
      default:
        throw const _Invalid(); // 0xc1 is never used
    }
  }

  static Object _ext(_Reader r, int n) {
    final type = r.u8().toSigned(8);
    final data = r.bytes(n);
    // -1 is the timestamp extension.
    if (type == -1 && (n == 4 || n == 8)) {
      final v = ByteData.sublistView(data);
      final secs = n == 4 ? v.getUint32(0) : v.getUint64(0) & 0x3ffffffff;
      return DateTime.fromMillisecondsSinceEpoch(
        secs * 1000,
        isUtc: true,
      ).toIso8601String();
    }
    return {'ext': type, 'data': 'base64:${base64Encode(data)}'};
  }

  static List<Object?> _array(_Reader r, int n) {
    if (n < 0 || n > r.b.length) throw const _Invalid();
    r.enter();
    final out = [for (var k = 0; k < n; k++) _item(r)];
    r.depth--;
    return out;
  }

  static Map<Object?, Object?> _map(_Reader r, int n) {
    if (n < 0 || n > r.b.length) throw const _Invalid();
    r.enter();
    final out = <Object?, Object?>{};
    for (var k = 0; k < n; k++) {
      final key = _item(r);
      out[key] = _item(r);
    }
    r.depth--;
    return out;
  }
}

/// gzip / zlib compressed payloads.
class Compression {
  Compression._();

  /// `gzip` or `zlib` when [b] starts like a compressed stream.
  static String? kind(Uint8List b) {
    if (b.length < 3) return null;
    if (b[0] == 0x1f && b[1] == 0x8b) return 'gzip';
    if (b[0] == 0x78 && (b[0] * 256 + b[1]) % 31 == 0) return 'zlib';
    return null;
  }

  /// Decompressed bytes, or null when [b] isn't a valid stream. Output is
  /// capped to keep hostile payloads from exhausting memory.
  static Uint8List? tryDecompress(Uint8List b, {int maxBytes = 16 << 20}) {
    final k = kind(b);
    if (k == null) return null;
    final sink = _CappedSink(maxBytes);
    try {
      (k == 'gzip' ? gzip.decoder : zlib.decoder).startChunkedConversion(sink)
        ..add(b)
        ..close();
      return sink.bytes.takeBytes();
    } catch (_) {
      return null;
    }
  }
}

/// Collects decompressed output and aborts past a size limit.
class _CappedSink implements Sink<List<int>> {
  _CappedSink(this.max);
  final int max;
  final bytes = BytesBuilder(copy: false);

  @override
  void add(List<int> chunk) {
    if (bytes.length + chunk.length > max) throw const _Invalid();
    bytes.add(chunk);
  }

  @override
  void close() {}
}
