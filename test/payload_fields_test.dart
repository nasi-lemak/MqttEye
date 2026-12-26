import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/payload_codec.dart';

List<(String, String)>? fields(Object? json) => PayloadCodec.fields(
  PayloadCodec.decode(Uint8List.fromList(utf8.encode(jsonEncode(json)))),
);

void main() {
  test('measurements come first, bookkeeping last', () {
    expect(
      fields({'timestamp': 1, 'seq': 4, 'temperature': 24.5, 'ok': true}),
      [
        ('temperature', '24.5'),
        ('ok', 'true'),
        ('timestamp', '1'),
        ('seq', '4'),
      ],
    );
  });

  test('a single group is opened without its name', () {
    expect(
      fields({
        'Time': '2026-01-01T10:00:00',
        'ENERGY': {'Total': 418.2, 'Power': 156},
      }),
      [('Total', '418.2'), ('Power', '156'), ('Time', '2026-01-01T10:00:00')],
    );
  });

  test('several groups keep their names, so values are not mixed up', () {
    expect(
      fields({
        'probe1': {'t': 1.5},
        'probe2': {'t': 2.5},
      }),
      [('probe1.t', '1.5'), ('probe2.t', '2.5')],
    );
  });

  test('a group never hides a field of the same name', () {
    expect(
      fields({
        'power': 1,
        'last': {'power': 2},
      }),
      [('power', '1'), ('last.power', '2')],
    );
  });

  test('long and nested values are shortened, not dropped', () {
    expect(
      fields({
        'list': [1, 2, 3],
        'rows': [
          {'a': 1},
          {'a': 2},
        ],
        'none': null,
        'empty': '',
        'note': 'x' * 60,
      }),
      [
        ('list', '[1 2 3]'),
        ('rows', '[2]'),
        ('none', 'null'),
        ('empty', '""'),
        ('note', '${'x' * 40}…'),
      ],
    );
  });

  test('anything that is not an object has no fields', () {
    expect(fields([1, 2]), isNull);
    expect(fields(12), isNull);
    expect(fields({}), isNull);
  });
}
