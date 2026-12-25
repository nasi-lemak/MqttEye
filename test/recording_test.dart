import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/models/connection_profile.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/broker_session.dart';
import 'package:mqtteye/services/mqtt_transport.dart';
import 'package:mqtteye/services/recorder.dart';
import 'package:mqtteye/services/replay_player.dart';

import 'fake_transport.dart';

int _id = 0;
MqttMessageRecord rec(String topic, String payload, {DateTime? at}) =>
    MqttMessageRecord(
      id: ++_id,
      topic: topic,
      payload: Uint8List.fromList(utf8.encode(payload)),
      qos: 1,
      retain: true,
      timestamp: at ?? DateTime.now(),
      userProperties: const {'k': 'v'},
    );

void main() {
  late Directory dir;
  setUp(() {
    dir = Directory.systemTemp.createTempSync('mqtteye-rec');
    FakeTransport.created.clear();
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('session records matching traffic and it can be read back', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(name: 'Plant', host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    await s.connect();
    await s.startRecording(dir, filter: 'line1/#');
    expect(s.isRecording, isTrue);
    final t0 = DateTime(2026, 1, 1, 8);
    s.ingest(rec('line1/speed', '12', at: t0));
    s.ingest(rec('line2/speed', '99', at: t0));
    s.ingest(rec('line1/state', 'RUN', at: t0.add(const Duration(seconds: 2))));
    s.publish(
      PublishRequest(topic: 'line1/cmd', payload: Uint8List.fromList([1, 2])),
    );
    final info = (await s.stopRecording())!;
    expect(info.messages, 3);
    expect(s.isRecording, isFalse);

    final list = await RecordingReader.list(dir);
    expect(list.single.connection, 'Plant');
    expect(list.single.messages, 3);
    expect(list.single.filter, 'line1/#');

    final msgs = await RecordingReader.messages(info.file).toList();
    expect(msgs.map((m) => m.topic), [
      'line1/speed',
      'line1/state',
      'line1/cmd',
    ]);
    expect(msgs.first.timestamp, t0);
    expect(msgs.first.qos, 1);
    expect(msgs.first.retain, isTrue);
    expect(msgs.first.userProperties, {'k': 'v'});
    expect(msgs.last.outgoing, isTrue);
    expect(msgs.last.payload, [1, 2]);
    s.dispose();
  });

  test('recording stops at the size limit', () async {
    final r = await SessionRecorder.start(
      dir,
      connection: 'c',
      broker: 'b',
      maxBytes: 300,
    );
    var ok = true;
    var n = 0;
    while (ok && n < 100) {
      ok = r.write(rec('t', 'x' * 50));
      n++;
    }
    expect(ok, isFalse);
    expect(n, lessThan(10));
    await r.stop();
  });

  test('a recording cut off inside a character can still be read', () async {
    final r = await SessionRecorder.start(dir, connection: 'c', broker: 'b');
    for (var i = 0; i < 3; i++) {
      r.write(rec('küche/ü', '$i'));
    }
    final file = (await r.stop()).file;
    final bytes = file.readAsBytesSync();
    file.writeAsBytesSync(bytes.sublist(0, bytes.lastIndexOf(0xC3) + 1));

    final listed = await RecordingReader.list(dir);
    expect(listed.single.messages, 2);
    final read = await RecordingReader.messages(file).toList();
    expect(read.map((m) => m.topic), ['küche/ü', 'küche/ü']);
  });

  test('a full disk stops the recording and says so', () async {
    final s = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      transportFactory: FakeTransport.factory,
    );
    await s.connect();
    final path = '${dir.path}/small.jsonl';
    final real = File(path);
    await IOOverrides.runZoned(
      () => s.startRecording(dir),
      createFile: (_) => _SmallDisk(real, 2000),
    );
    for (var i = 0; i < 50; i++) {
      s.ingest(rec('a/b', 'x' * 60));
      await pumpEventQueue();
    }
    expect(s.isRecording, isFalse);
    expect(s.recordingEnded, contains('could not store more'));
    expect(await s.stopRecording(), isNull);

    // What the notice claims is what the file holds.
    final kept = (await RecordingReader.messages(real).toList()).length;
    expect(kept, greaterThan(3));
    expect(s.recordingEnded, contains('$kept messages are saved'));
    s.dismissRecordingEnded();
    expect(s.recordingEnded, isNull);
    s.dispose();
  });

  test('a disk that is full from the start is reported at once', () async {
    final real = File('${dir.path}/none.jsonl');
    await expectLater(
      IOOverrides.runZoned(
        () => SessionRecorder.start(dir, connection: 'c', broker: 'b'),
        createFile: (_) => _SmallDisk(real, 10),
      ),
      throwsA(isA<FileSystemException>()),
    );
    expect(real.existsSync(), isFalse);
  });

  test('replay session loads a recording without firing alerts', () async {
    final r = await SessionRecorder.start(dir, connection: 'c', broker: 'b');
    for (var i = 0; i < 5; i++) {
      r.write(rec('room/temp', '${20 + i}'));
    }
    final info = await r.stop();
    final replay = BrokerSession(
      profile: ConnectionProfile(host: 'h'),
      isReplay: true,
    );
    final n = await replay.loadRecording(info.file);
    expect(n, 5);
    expect(replay.tree.find('room/temp')!.messageCount, 5);
    expect(replay.streamLength, 5);
    replay.dispose();
  });

  test('replay player re-publishes received messages to a broker', () async {
    final r = await SessionRecorder.start(dir, connection: 'c', broker: 'b');
    final t0 = DateTime(2026, 1, 1);
    r.write(rec('a', '1', at: t0));
    r.write(rec('b', '2', at: t0.add(const Duration(minutes: 10))));
    r.write(
      MqttMessageRecord(
        id: 99,
        topic: 'mine',
        payload: Uint8List(0),
        qos: 0,
        retain: false,
        timestamp: t0,
        outgoing: true,
      ),
    );
    final info = await r.stop();

    final target = BrokerSession(
      profile: ConnectionProfile(host: 'h', subscriptions: []),
      transportFactory: FakeTransport.factory,
    );
    await target.connect();
    final player = ReplayPlayer(file: info.file, target: target)
      ..speed = 1000
      ..maxGap = const Duration(milliseconds: 100);
    await player.start();
    final sent = FakeTransport.created.single.publishedRequests;
    expect(sent.map((p) => p.topic), ['a', 'b']);
    expect(sent.first.qos, 1);
    expect(sent.first.retain, isTrue);
    expect(player.sent, 2);
    expect(player.error, isNull);
    target.dispose();
  });
}

/// A file on a disk with room for [space] more bytes.
class _SmallDisk extends Fake implements File {
  _SmallDisk(this.real, this.space);
  final File real;
  final int space;

  @override
  String get path => real.path;
  @override
  Uri get uri => real.uri;
  @override
  Future<RandomAccessFile> open({FileMode mode = FileMode.read}) async =>
      _SmallDiskFile(await real.open(mode: mode), space);
  @override
  Future<FileSystemEntity> delete({bool recursive = false}) => real.delete();
}

class _SmallDiskFile extends Fake implements RandomAccessFile {
  _SmallDiskFile(this.real, this.space);
  final RandomAccessFile real;
  int space;

  @override
  Future<RandomAccessFile> writeFrom(
    List<int> buffer, [
    int start = 0,
    int? end,
  ]) async {
    final fits = min(space, buffer.length);
    await real.writeFrom(buffer, 0, fits);
    space -= fits;
    if (fits < buffer.length) {
      throw FileSystemException(
        'writeFrom failed',
        real.path,
        const OSError('No space left on device', 28),
      );
    }
    return this;
  }

  @override
  Future<RandomAccessFile> truncate(int length) => real.truncate(length);
  @override
  Future<void> close() => real.close();
}
