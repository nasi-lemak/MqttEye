import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mqtteye/core/redactor.dart';
import 'package:mqtteye/models/mqtt_message.dart';
import 'package:mqtteye/services/exporter.dart';
import 'package:mqtteye/services/recorder.dart';
import 'package:mqtteye/ui/screens/export_screen.dart';

var _id = 0;
MqttMessageRecord msg(String topic, Object payload) => MqttMessageRecord(
  id: ++_id,
  topic: topic,
  payload: Uint8List.fromList(
    payload is List<int> ? payload : utf8.encode('$payload'),
  ),
  qos: 1,
  retain: false,
  timestamp: DateTime(2026, 1, 1, 8, 0, _id),
);

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('mqtteye-export'));
  tearDown(() => dir.deleteSync(recursive: true));

  List<MqttMessageRecord> some() => [
    msg('gw/wifi', '{"ssid":"HomeNet","psk":"letmein99","rssi":-61}'),
    msg('ble/a4c1389f02be/temp', '21.5'),
    msg('cam/last', [0, 1, 2, 255]),
    msg('home/temp', '{"t":21.50}'),
  ];
  const secrets = ['HomeNet', 'letmein99', 'a4c1389f02be', 'AAEC', 'Plant KL'];

  group('redacted files contain nothing that was found', () {
    for (final f in [ExportFormat.json, ExportFormat.csv]) {
      test(f.name, () async {
        final e = await Exporter.prepare(
          ExportSource.messages(some(), name: 'Plant KL'),
          format: f,
          options: const RedactionOptions(),
          directory: dir,
        );
        final text = File(e.path).readAsStringSync();
        for (final s in secrets) {
          expect(text, isNot(contains(s)));
          expect('${e.path}${e.subject}', isNot(contains(s)));
        }
        expect('${e.path}${e.subject}', isNot(contains('Plant')));
        expect(text, contains('21.50'));
        expect((e.messages, e.changed), (4, 3));
        expect(e.otherSamples.single.topic, 'home/temp');
        if (f == ExportFormat.json) {
          final j = jsonDecode(text) as List;
          expect(j, hasLength(4));
          expect(j[0]['redacted'], isTrue);
          expect(j[0]['size'], 47);
          expect(j[3].containsKey('redacted'), isFalse);
        }
      });
    }
  });

  test('the original keeps everything and says what is in it', () async {
    final e = await Exporter.prepare(
      ExportSource.messages(some(), name: 'Plant KL'),
      format: ExportFormat.json,
      directory: dir,
    );
    expect(File(e.path).readAsStringSync(), contains('letmein99'));
    expect(e.redacted, isFalse);
    expect(e.found[Sensitive.secrets], 1);
    expect(e.changed, 3);
  });

  test('a name learned late is hidden early as well', () async {
    final e = await Exporter.prepare(
      ExportSource.messages([
        msg('door/7', 'please ask Tan Wei Ming'),
        msg('badge/tan.wei.ming', '1'),
        msg('lorry/2', '{"driver":"Tan Wei Ming"}'),
      ], name: 'x'),
      format: ExportFormat.json,
      options: const RedactionOptions(),
      directory: dir,
    );
    final text = File(e.path).readAsStringSync().toLowerCase();
    expect(text, isNot(contains('wei')));
    expect('[personal-1]'.allMatches(text), hasLength(3));
  });

  test('the preview shows each kind of message once', () async {
    final e = await Exporter.prepare(
      ExportSource.messages([
        for (var i = 1; i <= 50; i++)
          msg('gw/wifi', '{"psk":"x$i","rssi":-$i}'),
        msg('cam/x', '{"password":"abc"}'),
      ], name: 'x'),
      format: ExportFormat.json,
      options: const RedactionOptions(),
      directory: dir,
    );
    expect(
      [for (final s in e.changedSamples) (s.topic, s.similar)],
      [('gw/wifi', 49), ('cam/x', 0)],
    );
  });

  test('a branch keeps its shape', () async {
    final e = await Exporter.prepare(
      ExportSource.branch([
        msg('home/a4c1389f02be', '1'),
        msg('home/a4c1389f02be/temp', '21.5'),
        msg('home/a4c1389f02bf/temp', '22.5'),
      ], topic: 'home'),
      format: ExportFormat.branch,
      options: const RedactionOptions(),
      directory: dir,
    );
    expect(jsonDecode(File(e.path).readAsStringSync()), {
      '[address-1]': {'_value': 1, 'temp': 21.5},
      '[address-2]': {'temp': 22.5},
    });
  });

  test('a recording: redacted copy opens, the original is untouched', () async {
    final rec = await SessionRecorder.start(
      dir,
      connection: 'Plant KL',
      broker: 'mqtt://10.1.2.3:1883',
    );
    some().forEach(rec.write);
    final info = await rec.stop();
    final before = info.file.readAsBytesSync();

    final e = await Exporter.prepare(
      ExportSource.recording(info),
      format: ExportFormat.recording,
      options: const RedactionOptions(),
      directory: Directory('${dir.path}/out'),
    );
    final file = File(e.path);
    final text = file.readAsStringSync();
    for (final s in [...secrets, '10.1.2.3']) {
      expect(text, isNot(contains(s)));
      expect(text, isNot(contains(base64Encode(utf8.encode(s)))));
    }
    final copy = await RecordingReader.readInfo(file);
    expect((copy.messages, copy.connection, copy.broker), (4, '', ''));
    final msgs = await RecordingReader.messages(file).toList();
    expect(msgs[0].decoded.json, {
      'ssid': '[address-1]',
      'psk': '[secret]',
      'rssi': -61,
    });
    expect(msgs[3].decoded.text, '{"t":21.50}');
    expect(info.file.readAsBytesSync(), before);

    final original = await Exporter.prepare(
      ExportSource.recording(info),
      format: ExportFormat.recording,
      directory: Directory('${dir.path}/out'),
    );
    expect(original.path, info.file.path);
  });

  testWidgets('starts redacted, shows both sides, original is a choice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    PreparedExport? sent;
    Future<void> settle() async {
      for (var i = 0; i < 60; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await tester.pump(const Duration(milliseconds: 100));
        if (find.byType(LinearProgressIndicator).evaluate().isEmpty) break;
      }
    }

    await tester.pumpWidget(
      MaterialApp(
        home: ExportScreen(
          source: ExportSource.messages(some(), name: 'Plant KL'),
          formats: const [ExportFormat.json, ExportFormat.csv],
          directory: dir,
          onDone: (e) => sent = e,
        ),
      ),
    );
    // Nothing can be sent while the search runs.
    await tester.tap(find.text('Share redacted copy'));
    expect(sent, isNull);
    await settle();

    expect(find.text('Hidden in 3 of 4 messages.'), findsOneWidget);
    expect(find.textContaining('letmein99'), findsOneWidget); // before
    expect(find.textContaining('[secret]'), findsOneWidget); // after
    await tester.tap(find.textContaining('Without findings'));
    await tester.pump();
    expect(find.text('home/temp'), findsOneWidget);
    await tester.tap(find.text('Share redacted copy'));
    expect(sent!.redacted, isTrue);
    final first = sent!.path;

    await tester.tap(find.text('What to hide'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'home');
    await tester.pump();
    await tester.tap(find.text('Share redacted copy'));
    expect(sent!.path, first, reason: 'must wait for the new words');
    await tester.pump(const Duration(milliseconds: 600));
    await settle();
    expect(find.text('Hidden in 4 of 4 messages.'), findsOneWidget);

    await tester.tap(find.text('Original'));
    await tester.pump();
    await settle();
    expect(
      find.text('Sensitive information in 3 of 4 messages will be readable.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Share original'));
    expect(sent!.redacted, isFalse);
    // Superseded files are gone.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    expect(dir.listSync(), hasLength(1));
  });
}
