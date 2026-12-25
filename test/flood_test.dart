// The real client libraries against a small broker inside the test that sends
// far more at once than a socket normally delivers. Before the app took over
// cutting the input into packets, this froze it for half a minute.
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/packet_framer.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/services/mqtt_transport.dart';

List<int> packet(int first, List<int> body) {
  final out = <int>[first];
  var n = body.length;
  do {
    out.add((n & 0x7f) | (n > 0x7f ? 0x80 : 0));
    n >>= 7;
  } while (n > 0);
  return out..addAll(body);
}

List<int> text(String s) => [s.length >> 8, s.length & 0xff, ...utf8.encode(s)];

/// Answers CONNECT and SUBSCRIBE, then sends [flood] in one go.
Future<ServerSocket> broker(MqttVersion v, Uint8List flood) async {
  final server = await ServerSocket.bind('127.0.0.1', 0);
  final v5 = v == MqttVersion.v5;
  server.listen((socket) {
    socket.done.ignore();
    final framer = PacketFramer();
    socket.listen((data) {
      framer.add(data);
      for (var p = framer.next(); p != null; p = framer.next()) {
        switch (p[0] >> 4) {
          case 1:
            socket.add(packet(0x20, [0, 0, if (v5) 0]));
          case 8:
            socket.add(packet(0x90, [p[2], p[3], if (v5) 0, 0]));
            socket.add(flood);
          case 12:
            socket.add([0xd0, 0]);
        }
      }
    }, onError: (_) {});
  });
  return server;
}

void main() {
  for (final v in MqttVersion.values) {
    List<int> publish(String topic, List<int> payload) =>
        packet(0x30, [...text(topic), if (v == MqttVersion.v5) 0, ...payload]);

    Future<(MqttTransport, List<IncomingMessage>, Future<int> Function(int))>
    connect(List<int> flood, {List<String>? unreadable}) async {
      final server = await broker(v, Uint8List.fromList(flood));
      addTearDown(server.close);
      final t = MqttTransport.forProfile(
        ConnectionProfile(
          host: '127.0.0.1',
          port: server.port,
          version: v,
          subscriptions: [],
        ),
      );
      addTearDown(t.dispose);
      await t.connect('flood');
      final got = <IncomingMessage>[];
      t.messages.listen(got.add);
      t.onUnreadablePacket = unreadable?.add;
      t.subscribe(SubscriptionSpec(filter: '#'));

      /// Waits for [n] messages; returns the longest stall in milliseconds.
      Future<int> receive(int n) async {
        var worst = 0;
        final beat = Stopwatch()..start();
        final limit = Stopwatch()..start();
        while (got.length < n && limit.elapsed.inSeconds < 40) {
          await Future<void>.delayed(const Duration(milliseconds: 2));
          worst = max(worst, beat.elapsedMilliseconds);
          beat.reset();
        }
        return worst;
      }

      return (t, got, receive);
    }

    test('MQTT ${v.label}: 40,000 messages at once', () async {
      const n = 40000;
      final (t, got, receive) = await connect([
        for (var i = 0; i < n; i++)
          ...publish('load/device${i % 500}', utf8.encode('{"seq": $i}')),
      ]);
      final worst = await receive(n);
      // ignore: avoid_print
      print('MQTT ${v.label}: longest stall $worst ms');
      expect(got.length, n);
      expect(utf8.decode(got.last.payload), '{"seq": ${n - 1}}');
      for (var i = 0; i < n; i += 997) {
        expect(utf8.decode(got[i].payload), '{"seq": $i}');
      }
      expect(t.backlog, 0);
      // Generous for slow machines; the freeze was 14,000 to 30,000.
      expect(worst, lessThan(1500));
    }, timeout: const Timeout(Duration(seconds: 60)));

    test('MQTT ${v.label}: large messages arrive unchanged', () async {
      final big = Uint8List.fromList([
        for (var i = 0; i < 3000000; i++) i * 7 & 0xff,
      ]);
      final (_, got, receive) = await connect([
        ...publish('a', [1]),
        ...publish('cam', big),
        ...publish('b', [2]),
      ]);
      await receive(3);
      expect(got.map((m) => m.topic), ['a', 'cam', 'b']);
      expect(got[1].payload, big);
    });

    test('MQTT ${v.label}: a broken packet is skipped, not fatal', () async {
      final unreadable = <String>[];
      final (_, got, receive) = await connect([
        ...publish('a', [1]),
        // A topic longer than its packet.
        ...packet(0x30, [0, 200, 65, 66]),
        ...publish('b', [2]),
      ], unreadable: unreadable);
      await receive(2);
      expect(got.map((m) => m.topic), ['a', 'b']);
      expect(unreadable, hasLength(1));
    });
  }
}
