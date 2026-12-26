import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/formatters.dart';
import '../core/redactor.dart';
import '../core/tree_export.dart';
import '../models/mqtt_message.dart';
import 'recorder.dart';

enum ExportFormat {
  json('json', 'application/json'),
  csv('csv', 'text/csv'),

  /// A recording, as [SessionRecorder] writes it.
  recording('jsonl', 'application/x-ndjson'),

  /// The latest values of a branch as nested JSON.
  branch('json', 'application/json');

  const ExportFormat(this.extension, this.mime);
  final String extension;
  final String mime;
}

/// What is going to leave the app. Holds copies only: preparing or sharing an
/// export never changes the messages in the app or a recording on disk.
class ExportSource {
  /// Messages in memory. [name] is a connection or a topic.
  ExportSource.messages(
    Iterable<MqttMessageRecord> messages, {
    required this.name,
    this.nameIsTopic = false,
  }) : messages = messages.toList(growable: false),
       recording = null,
       skipLevels = 0;

  /// The latest values below [topic].
  ExportSource.branch(
    Iterable<MqttMessageRecord> latest, {
    required String topic,
  }) : messages = latest.toList(growable: false),
       name = topic,
       nameIsTopic = true,
       recording = null,
       skipLevels = topic.split('/').length;

  ExportSource.recording(RecordingInfo info)
    : messages = const [],
      name = info.connection,
      nameIsTopic = false,
      recording = info,
      skipLevels = 0;

  final List<MqttMessageRecord> messages;
  final String name;
  final bool nameIsTopic;
  final RecordingInfo? recording;
  final int skipLevels;

  Stream<MqttMessageRecord> read() => recording == null
      ? Stream.fromIterable(messages)
      : RecordingReader.messages(recording!.file);
}

/// One line of the preview.
class ExportSample {
  ExportSample({
    required this.topic,
    required this.payload,
    this.topicBefore,
    this.payloadBefore,
    this.kinds = const {},
  });

  /// As it will be written.
  final String topic;
  final String payload;

  /// Null when unchanged.
  final String? topicBefore;
  final String? payloadBefore;
  final Set<Sensitive> kinds;

  /// Messages on the same topic that differ only in their numbers.
  int similar = 0;
}

/// A finished file and what is in it.
class PreparedExport {
  PreparedExport({
    required this.path,
    required this.subject,
    required this.format,
    required this.redacted,
    required this.messages,
    required this.changed,
    required this.found,
    required this.changedSamples,
    required this.otherSamples,
  });

  final String path;
  final String subject;
  final ExportFormat format;

  /// False for a file with everything as received.
  final bool redacted;
  final int messages;

  /// Messages in which something was hidden or, for an original, would be.
  final int changed;
  final Map<Sensitive, int> found;
  final List<ExportSample> changedSamples;

  /// Messages without a finding, one per topic: to look for what was missed.
  final List<ExportSample> otherSamples;
}

/// Writes messages to a file and opens the platform share sheet.
class Exporter {
  Exporter._();

  static const maxSamples = 200;
  static const _previewLength = 4000;
  static final _digits = RegExp(r'\d+(?:\.\d+)?');

  static String toJson(Iterable<MqttMessageRecord> messages) =>
      const JsonEncoder.withIndent('  ')
          .convert(messages.map((m) => m.toJson()).toList());

  static String toCsv(Iterable<MqttMessageRecord> messages) =>
      [csvHeader, for (final m in messages) csvLine(m.toJson())].join('\n');

  static const csvHeader =
      'timestamp,direction,topic,qos,retain,size,encoding,payload';

  static String csvLine(Map<String, dynamic> j) {
    String esc(Object? v) {
      final s = '${v ?? ''}';
      if (s.contains(RegExp(r'[",\n\r]'))) {
        return '"${s.replaceAll('"', '""')}"';
      }
      return s;
    }

    return [for (final k in csvHeader.split(',')) esc(j[k])].join(',');
  }

  /// Where exports wait for the share sheet.
  static Future<Directory> directory() async =>
      Directory('${(await getTemporaryDirectory()).path}/exports')
          .create(recursive: true);

  /// Deletes earlier exports. The app that received one has its own copy.
  static Future<void> cleanUp() async {
    try {
      final d = await directory();
      await d.delete(recursive: true);
    } catch (_) {
      // Another attempt follows with the next export or start.
    }
  }

  /// Writes the file. [options] null: everything as received; the findings
  /// are still counted, to warn about them.
  static Future<PreparedExport> prepare(
    ExportSource source, {
    required ExportFormat format,
    RedactionOptions? options,
    Directory? directory,
  }) async {
    final dir = directory ?? await Exporter.directory();
    await dir.create(recursive: true);
    final stamp = DateTime.now();
    // Searching thousands of payloads must not hold up the screen.
    return Isolate.run(() => _write(source, format, options, dir.path, stamp));
  }

  static Future<PreparedExport> _write(
    ExportSource source,
    ExportFormat format,
    RedactionOptions? options,
    String dir,
    DateTime now,
  ) async {
    final redactor = Redactor(options ?? const RedactionOptions());
    final redact = options != null;
    // Whom any message names must be hidden in all of them.
    await for (final m in source.read()) {
      if (redactor.mayName(m)) redactor.redact(m);
    }

    var name = source.name;
    if (redact) {
      name = source.nameIsTopic
          ? redactor.topic(name)
          : options.hideBroker
          ? ''
          : redactor.text(name);
    }
    final what = format == ExportFormat.recording ? 'recording' : 'export';
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    final path = [
      '$dir/mqtteye',
      what,
      if (safe.isNotEmpty) safe,
      if (redact) 'redacted',
      '${Fmt.fileStamp(now)}-${now.millisecond}.${format.extension}',
    ].join('-');

    // The original recording is shared as it is, without a copy.
    final original = !redact && format == ExportFormat.recording;
    final out = original ? null : File(path).openWrite();
    final rec = source.recording;
    if (out != null) {
      if (format == ExportFormat.recording) {
        out.writeln(
          SessionRecorder.encodeHeader(
            connection: name,
            broker: options!.hideBroker ? '' : redactor.text(rec?.broker ?? ''),
            started: rec?.started ?? now,
            filter: redactor.topic(rec?.filter ?? '#'),
            redacted: true,
          ),
        );
      } else if (format == ExportFormat.csv) {
        out.writeln(redact ? '$csvHeader,redacted' : csvHeader);
      } else if (format == ExportFormat.json) {
        out.write('[');
      }
    }

    var count = 0, changed = 0;
    final found = <Sensitive, int>{};
    final changedSamples = <String, ExportSample>{};
    final others = <String, ExportSample>{};
    final branch = <MqttMessageRecord>[];
    await for (final m in source.read()) {
      final r = redactor.redact(m);
      final w = redact ? r.message : m;
      r.hidden.forEach((k, n) => found[k] = (found[k] ?? 0) + n);
      if (r.changed) {
        changed++;
        final text = r.message.decoded.text ?? '';
        final shape =
            '${w.topic}|${(text.length > 1000 ? text.substring(0, 1000) : text).replaceAll(_digits, '0')}';
        if (changedSamples[shape] case final same?) {
          same.similar++;
        } else if (changedSamples.length < maxSamples) {
          changedSamples[shape] = _sample(w, m, r.hidden.keys.toSet());
        }
      } else if (others.length < maxSamples || others.containsKey(w.topic)) {
        others[w.topic] = _sample(w, m, const {});
      }
      switch (format) {
        case _ when out == null:
          break;
        case ExportFormat.recording:
          out.writeln(SessionRecorder.encodeLine(w, redacted: r.changed));
        case ExportFormat.branch:
          branch.add(w);
        case ExportFormat.json || ExportFormat.csv:
          final j = w.toJson();
          if (redact) {
            // The size on the wire is part of what is being looked at.
            j['size'] = m.size;
            if (r.changed) j['redacted'] = true;
          }
          if (format == ExportFormat.csv) {
            out.writeln(redact ? '${csvLine(j)},${r.changed}' : csvLine(j));
          } else {
            out.write(count == 0 ? '\n' : ',\n');
            out.write(const JsonEncoder.withIndent('  ').convert(j));
          }
      }
      // Keeps the memory in step with the disk for large recordings.
      if (++count % 500 == 0) await out?.flush();
    }
    if (out != null) {
      if (format == ExportFormat.json) out.write('\n]\n');
      if (format == ExportFormat.branch) {
        out.write(
          const JsonEncoder.withIndent(
            '  ',
          ).convert(TreeExport.fromMessages(branch, skip: source.skipLevels)),
        );
      }
      await out.flush();
      await out.close();
    }
    return PreparedExport(
      path: original ? rec!.file.path : path,
      subject: name.isEmpty ? 'MqttEye $what' : 'MqttEye $what: $name',
      format: format,
      redacted: redact,
      messages: count,
      changed: changed,
      found: found,
      changedSamples: changedSamples.values.toList(),
      otherSamples: others.values.toList(),
    );
  }

  static ExportSample _sample(
    MqttMessageRecord w,
    MqttMessageRecord m,
    Set<Sensitive> kinds,
  ) {
    String text(MqttMessageRecord r) {
      final d = r.decoded;
      final s =
          d.text ??
          'base64:${base64Encode(r.payload.length > 300 ? r.payload.sublist(0, 300) : r.payload)}';
      final props = r.userProperties.isEmpty ? '' : '\n${r.userProperties}';
      final all = '$s$props';
      return all.length > _previewLength
          ? '${all.substring(0, _previewLength)}…'
          : all;
    }

    final after = text(w), before = text(m);
    return ExportSample(
      topic: w.topic,
      payload: after,
      topicBefore: w.topic == m.topic ? null : m.topic,
      payloadBefore: after == before ? null : before,
      kinds: kinds,
    );
  }

  static Future<void> share(PreparedExport e) => SharePlus.instance.share(
    ShareParams(
      files: [XFile(e.path, mimeType: e.format.mime)],
      subject: e.subject,
    ),
  );
}
