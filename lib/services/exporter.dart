import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../core/formatters.dart';
import '../models/mqtt_message.dart';

enum ExportFormat { json, csv }

/// Writes messages to a file and opens the platform share sheet.
class Exporter {
  Exporter._();

  static String toJson(Iterable<MqttMessageRecord> messages) =>
      const JsonEncoder.withIndent('  ')
          .convert(messages.map((m) => m.toJson()).toList());

  static String toCsv(Iterable<MqttMessageRecord> messages) {
    String esc(Object? v) {
      final s = '${v ?? ''}';
      if (s.contains(RegExp(r'[",\n\r]'))) {
        return '"${s.replaceAll('"', '""')}"';
      }
      return s;
    }

    final sb = StringBuffer(
      'timestamp,direction,topic,qos,retain,size,encoding,payload\n',
    );
    for (final m in messages) {
      final j = m.toJson();
      sb.writeln(
        [
          j['timestamp'],
          j['direction'],
          j['topic'],
          j['qos'],
          j['retain'],
          j['size'],
          j['encoding'],
          j['payload'],
        ].map(esc).join(','),
      );
    }
    return sb.toString();
  }

  static Future<void> share(
    Iterable<MqttMessageRecord> messages, {
    required ExportFormat format,
    required String name,
  }) async {
    final content = format == ExportFormat.json
        ? toJson(messages)
        : toCsv(messages);
    final dir = await getTemporaryDirectory();
    final safe = name.replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_');
    final file = File(
      '${dir.path}/mqtteye-$safe-${Fmt.fileStamp(DateTime.now())}.${format.name}',
    );
    await file.writeAsString(content);
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: format == ExportFormat.json
                ? 'application/json'
                : 'text/csv',
          ),
        ],
        subject: 'MqttEye export – $name',
      ),
    );
  }
}
