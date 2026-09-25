import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/binary_formats.dart';
import 'package:mqtteye/core/payload_codec.dart';

Uint8List h(String hex) => Uint8List.fromList([
  for (var i = 0; i < hex.length; i += 2)
    int.parse(hex.substring(i, i + 2), radix: 16),
]);

void main() {
  group('CBOR', () {
    test('RFC 8949 examples', () {
      expect(Cbor.tryDecode(h('00')), 0);
      expect(Cbor.tryDecode(h('1903e8')), 1000);
      expect(Cbor.tryDecode(h('3863')), -100);
      expect(Cbor.tryDecode(h('f93c00')), 1.0);
      expect(Cbor.tryDecode(h('fb3ff199999999999a')), 1.1);
      expect(Cbor.tryDecode(h('f5')), true);
      expect(Cbor.tryDecode(h('6449455446')), 'IETF');
      expect(Cbor.tryDecode(h('4401020304')), 'base64:AQIDBA==');
      expect(Cbor.tryDecode(h('83010203')), [1, 2, 3]);
      expect(Cbor.tryDecode(h('a26161016162820203')), {
        'a': 1,
        'b': [2, 3],
      });
      expect(Cbor.tryDecode(h('bf61610161629f0203ffff')), {
        'a': 1,
        'b': [2, 3],
      });
      // Tag 1 (epoch time) shows its value.
      expect(Cbor.tryDecode(h('c11a514b67b0')), 1363896240);
    });

    test('rejects truncated or trailing data', () {
      expect(Cbor.tryDecode(h('a26161')), isNull);
      expect(Cbor.tryDecode(h('0000')), isNull);
      expect(Cbor.tryDecode(h('9bffffffffffffffff')), isNull);
    });

    test('rejects a break code outside indefinite-length items', () {
      expect(Cbor.tryDecode(h('a16161ff')), isNull);
      expect(Cbor.tryDecode(h('81ff')), isNull);
      expect(Cbor.tryDecode(h('9fc6ffff')), isNull);
      // Must not throw while auto-detecting either.
      expect(PayloadCodec.decode(h('a16161ff')).isBinary, isTrue);
    });

    test('limits nesting through tags and string chunks', () {
      final tags = Uint8List.fromList([
        ...h('a16161'),
        ...List.filled(100000, 0xc6),
        0x01,
      ]);
      expect(Cbor.tryDecode(tags), isNull);
      final chunks = Uint8List.fromList([
        ...h('a16161'),
        ...List.filled(100000, 0x5f),
      ]);
      expect(Cbor.tryDecode(chunks), isNull);
    });
  });

  group('MessagePack', () {
    test('common types', () {
      // {"compact": true, "schema": 0}
      expect(MsgPack.tryDecode(h('82a7636f6d70616374c3a6736368656d6100')), {
        'compact': true,
        'schema': 0,
      });
      expect(MsgPack.tryDecode(h('93ff01cd0100')), [-1, 1, 256]);
      expect(MsgPack.tryDecode(h('cb3ff8000000000000')), 1.5);
      expect(MsgPack.tryDecode(h('c403010203')), 'base64:AQID');
      expect(MsgPack.tryDecode(h('d0ff')), -1);
      expect(MsgPack.tryDecode(h('c1')), isNull);
      expect(MsgPack.tryDecode(h('82a161')), isNull);
    });
  });

  group('auto detection in PayloadCodec', () {
    test('MessagePack and CBOR maps decode to JSON', () {
      final mp = PayloadCodec.decode(h('82a7636f6d70616374c3a6736368656d6100'));
      expect(mp.decoder, 'MessagePack');
      expect(mp.json, {'compact': true, 'schema': 0});

      final cb = PayloadCodec.decode(h('a26161016162820203'));
      expect(cb.decoder, 'CBOR');
      expect(cb.isJson, isTrue);
    });

    test('gzip and zlib payloads are unpacked', () {
      final json = utf8.encode('{"temperature": 21.5}');
      final gz = PayloadCodec.decode(Uint8List.fromList(gzip.encode(json)));
      expect(gz.decoder, 'gzip');
      expect(gz.json, {'temperature': 21.5});

      final zl = PayloadCodec.decode(
        Uint8List.fromList(zlib.encode(utf8.encode('hello world'))),
      );
      expect(zl.decoder, 'zlib');
      expect(zl.text, 'hello world');
    });

    test('decompression is capped', () {
      final big = Uint8List.fromList(gzip.encode(Uint8List(1 << 20)));
      expect(Compression.tryDecompress(big, maxBytes: 1000), isNull);
      expect(Compression.tryDecompress(big)!.length, 1 << 20);
    });

    test('other binary stays binary', () {
      expect(PayloadCodec.decode(h('00ff10')).isBinary, isTrue);
      expect(PayloadCodec.decode(h('1f8b0000')).isBinary, isTrue);
      expect(
        PayloadCodec.render(h('a26161016162820203'), PayloadFormat.cbor),
        contains('"a": 1'),
      );
      expect(
        PayloadCodec.render(h('00ff'), PayloadFormat.msgpack),
        '(not valid MessagePack)',
      );
    });
  });
}
