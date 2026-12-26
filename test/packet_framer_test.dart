import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/packet_framer.dart';

Uint8List packet(int type, int length, int fill) {
  final head = <int>[type << 4];
  var n = length;
  do {
    var b = n & 0x7f;
    n >>= 7;
    if (n > 0) b |= 0x80;
    head.add(b);
  } while (n > 0);
  return Uint8List.fromList([...head, ...List.filled(length, fill)]);
}

void main() {
  test('packets come out whole however the network cuts them', () {
    final random = Random(1);
    final packets = [
      for (var i = 0; i < 400; i++)
        packet(
          1 + i % 14,
          // Around the places where the length needs another byte.
          [0, 1, 127, 128, random.nextInt(300), 16383, 16384][i % 7],
          i % 256,
        ),
    ];
    final wire = [for (final p in packets) ...p];
    for (final most in [1, 7, 1500, 65536, wire.length]) {
      final f = PacketFramer();
      final out = <Uint8List>[];
      for (var at = 0; at < wire.length;) {
        final n = min(
          most == 1 ? 1 : 1 + random.nextInt(most),
          wire.length - at,
        );
        f.add(Uint8List.fromList(wire.sublist(at, at + n)));
        at += n;
        for (var p = f.next(); p != null; p = f.next()) {
          out.add(p);
        }
      }
      expect(out.length, packets.length, reason: 'pieces up to $most');
      for (var i = 0; i < out.length; i++) {
        expect(out[i], packets[i]);
      }
      expect(f.pending, 0);
    }
  });

  test('a list from the network is never written to', () {
    final f = PacketFramer();
    final first = Uint8List.fromList([...packet(3, 2, 9), 0x30]);
    final copy = Uint8List.fromList(first);
    f.add(first);
    expect(f.next(), isNotNull);
    f.add([5, 1, 2, 3, 4, 5]);
    expect(f.next(), [0x30, 5, 1, 2, 3, 4, 5]);
    expect(first, copy);
  });

  test('an impossible length is passed on for the library to reject', () {
    final f = PacketFramer()..add([0x30, 0xff, 0xff, 0xff, 0xff, 1, 2]);
    expect(f.next(), hasLength(7));
    expect(f.next(), isNull);
  });

  test('a large packet in small pieces takes time in proportion', () {
    final p = packet(3, 8 * 1024 * 1024, 7);
    final f = PacketFramer();
    final sw = Stopwatch()..start();
    for (var at = 0; at < p.length; at += 1400) {
      f.add(Uint8List.sublistView(p, at, min(at + 1400, p.length)));
      if (at + 1400 < p.length) expect(f.next(), isNull);
    }
    expect(f.next(), hasLength(p.length));
    expect(sw.elapsedMilliseconds, lessThan(1000));
  });
}
