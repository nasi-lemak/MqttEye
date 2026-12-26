import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

import '../core/formatters.dart';
import '../core/topic_matcher.dart';
import '../models/mqtt_message.dart';
import '../l10n/l10n.dart';

/// Header of a recording file (first line).
class RecordingInfo {
  RecordingInfo({
    required this.file,
    required this.connection,
    required this.broker,
    required this.started,
    this.profileId,
    this.filter = '#',
    this.messages = 0,
    this.bytes = 0,
    this.ended,
  });

  final File file;
  final String connection;
  final String broker;

  /// The connection it was made with, whatever that is called now.
  final String? profileId;
  final DateTime started;
  final String filter;
  int messages;
  int bytes;
  DateTime? ended;

  String get name => file.uri.pathSegments.last;
  Duration? get duration => ended?.difference(started);
}

/// Writes messages to a JSON Lines file:
///
///     {"format":"mqtteye.recording","version":1,...}   (header)
///     {"t":1700000000000,"topic":"a/b","q":0,"r":false,"d":"in","p":"base64"}
class SessionRecorder {
  SessionRecorder._(this.info, this._file, this.maxBytes);

  /// Starts a recording in [dir] for connection [connection].
  static Future<SessionRecorder> start(
    Directory dir, {
    required String connection,
    required String broker,
    String? profileId,
    String filter = '#',
    int maxBytes = 200 * 1024 * 1024,
  }) async {
    await dir.create(recursive: true);
    final now = DateTime.now();
    final safe = connection.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    // Milliseconds keep a quick stop/start from overwriting the last file.
    final file = File(
      '${dir.path}/$safe-${Fmt.fileStamp(now)}-${now.millisecond.toString().padLeft(3, '0')}.jsonl',
    );
    final out = await file.open(mode: FileMode.write);
    final info = RecordingInfo(
      file: file,
      connection: connection,
      broker: broker,
      profileId: profileId,
      started: now,
      filter: filter,
    );
    final recorder = SessionRecorder._(info, out, maxBytes);
    recorder._append(
      encodeHeader(
        connection: connection,
        broker: broker,
        profileId: profileId,
        started: now,
        filter: filter,
      ),
    );
    await recorder._writing;
    if (recorder.failure case final e?) {
      try {
        await file.delete();
      } catch (_) {}
      throw e;
    }
    return recorder;
  }

  final RecordingInfo info;
  final RandomAccessFile _file;
  final int maxBytes;
  bool _closed = false;

  /// Set when the device could not store the recording (usually a full disk).
  /// Everything counted in [info] up to then is in the file.
  FileSystemException? failure;

  /// Called once when [failure] is set.
  void Function()? onFailure;

  final _pending = BytesBuilder(copy: false);
  var _pendingMessages = 0;
  Future<void>? _writing;

  void _append(String line) {
    _pending.add(utf8.encode('$line\n'));
    _writing ??= _drain();
  }

  Future<void> _drain() async {
    try {
      while (_pending.isNotEmpty) {
        final bytes = _pending.takeBytes();
        final messages = _pendingMessages;
        _pendingMessages = 0;
        await _file.writeFrom(bytes);
        _storedBytes += bytes.length;
        _storedMessages += messages;
      }
    } on FileSystemException catch (e) {
      failure = e;
      _closed = true;
      info
        ..ended = DateTime.now()
        ..messages = _storedMessages
        ..bytes = _storedBytes;
      try {
        // Leave no half-written message behind.
        await _file.truncate(_storedBytes);
        await _file.close();
      } catch (_) {}
      onFailure?.call();
    } finally {
      _writing = null;
    }
  }

  var _storedBytes = 0;
  var _storedMessages = 0;

  bool get isActive => !_closed;

  /// True once [maxBytes] was reached (recording stops automatically).
  bool get isFull => info.bytes >= maxBytes;

  /// One message as a line of the file.
  static String encodeLine(MqttMessageRecord m, {bool redacted = false}) =>
      jsonEncode({
        't': m.timestamp.millisecondsSinceEpoch,
        'topic': m.topic,
        'q': m.qos,
        'r': m.retain,
        'd': m.outgoing ? 'out' : 'in',
        'p': base64Encode(m.payload),
        if (m.userProperties.isNotEmpty) 'up': m.userProperties,
        if (m.contentType != null) 'ct': m.contentType,
        if (redacted) 'redacted': true,
      });

  static String encodeHeader({
    required String connection,
    required String broker,
    required DateTime started,
    required String filter,
    String? profileId,
    bool redacted = false,
  }) => jsonEncode({
    'format': 'mqtteye.recording',
    'version': 1,
    'connection': connection,
    'broker': broker,
    'connectionId': ?profileId,
    'started': started.toIso8601String(),
    'filter': filter,
    if (redacted) 'redacted': true,
  });

  /// Appends [m] if it matches the filter. Returns false once full/closed.
  bool write(MqttMessageRecord m) {
    if (_closed || isFull) return false;
    if (!TopicMatcher.matches(info.filter, m.topic)) return true;
    final line = encodeLine(m);
    _pendingMessages++;
    _append(line);
    info.messages++;
    info.bytes += line.length + 1;
    return !isFull;
  }

  Future<RecordingInfo> stop() async {
    if (!_closed) {
      _closed = true;
      info.ended = DateTime.now();
      await _writing;
      if (failure == null) await _file.close();
    }
    return info;
  }
}

/// Reads recordings back.
class RecordingReader {
  RecordingReader._();

  static Future<RecordingInfo> readInfo(File file) async {
    final lines = file
        .openRead()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());
    Map<String, dynamic>? header;
    var count = 0;
    DateTime? last;
    await for (final line in lines) {
      if (header == null) {
        header = jsonDecode(line) as Map<String, dynamic>;
        if (header['format'] != 'mqtteye.recording') {
          throw FormatException(l10n.notAnMqtteyeRecording);
        }
        continue;
      }
      // The last line is incomplete when the app was ended while recording.
      if (!line.endsWith('}')) continue;
      count++;
      final t = RegExp(r'"t":(\d+)').firstMatch(line)?.group(1);
      if (t != null) last = DateTime.fromMillisecondsSinceEpoch(int.parse(t));
    }
    if (header == null) throw FormatException(l10n.emptyRecording);
    final started = DateTime.parse(header['started'] as String);
    return RecordingInfo(
      file: file,
      connection: header['connection'] as String? ?? '',
      broker: header['broker'] as String? ?? '',
      profileId: header['connectionId'] as String?,
      started: started,
      filter: header['filter'] as String? ?? '#',
      messages: count,
      bytes: await file.length(),
      ended: last ?? started,
    );
  }

  /// Streams the messages of [file] in recorded order.
  static Stream<MqttMessageRecord> messages(File file) async* {
    final lines = file
        .openRead()
        .transform(const Utf8Decoder(allowMalformed: true))
        .transform(const LineSplitter());
    var first = true;
    var id = 0;
    await for (final line in lines) {
      if (first) {
        first = false;
        continue;
      }
      if (line.isEmpty) continue;
      try {
        final j = jsonDecode(line) as Map<String, dynamic>;
        yield MqttMessageRecord(
          id: ++id,
          topic: j['topic'] as String,
          payload: Uint8List.fromList(base64Decode(j['p'] as String)),
          qos: (j['q'] as num?)?.toInt() ?? 0,
          retain: j['r'] as bool? ?? false,
          outgoing: j['d'] == 'out',
          timestamp: DateTime.fromMillisecondsSinceEpoch(
            (j['t'] as num).toInt(),
          ),
          userProperties:
              (j['up'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ??
              const {},
          contentType: j['ct'] as String?,
        );
      } catch (e) {
        debugPrint('Skipping bad recording line: $e');
      }
    }
  }

  /// All recordings in [dir], newest first.
  static Future<List<RecordingInfo>> list(Directory dir) async {
    if (!await dir.exists()) return [];
    final files = await dir
        .list()
        .where((e) => e is File && e.path.endsWith('.jsonl'))
        .cast<File>()
        .toList();
    final out = <RecordingInfo>[];
    for (final f in files) {
      try {
        out.add(await readInfo(f));
      } catch (e) {
        debugPrint('Unreadable recording ${f.path}: $e');
      }
    }
    out.sort((a, b) => b.started.compareTo(a.started));
    return out;
  }
}
