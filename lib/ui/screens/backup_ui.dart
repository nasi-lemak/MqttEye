import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/formatters.dart';
import '../../services/app_settings.dart';
import '../../services/backup.dart';
import '../../services/profile_store.dart';
import '../widgets/common.dart';

/// Asks for a passphrase; null when cancelled. [confirm] asks twice.
Future<String?> _askPassphrase(
  BuildContext context, {
  required String title,
  required String message,
  bool confirm = false,
  bool allowEmpty = false,
}) {
  final a = TextEditingController();
  final b = TextEditingController();
  String? error;
  return showDialog<String>(
    context: context,
    builder: (ctx) => DisposeWith(
      controllers: [a, b],
      child: StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(message),
              const SizedBox(height: 12),
              TextField(
                controller: a,
                obscureText: true,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Passphrase'),
              ),
              if (confirm)
                TextField(
                  controller: b,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Repeat passphrase',
                    errorText: error,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            if (allowEmpty)
              TextButton(
                onPressed: () => Navigator.pop(ctx, ''),
                child: Text(confirm ? 'Without passwords' : 'Skip passwords'),
              ),
            FilledButton(
              onPressed: () {
                if (a.text.isEmpty) {
                  setLocal(() => error = 'Enter a passphrase');
                  return;
                }
                if (confirm && a.text != b.text) {
                  setLocal(() => error = 'The passphrases differ');
                  return;
                }
                Navigator.pop(ctx, a.text);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Creates a backup file and opens the share sheet to save it.
Future<void> createBackup(BuildContext context) async {
  final store = context.read<ProfileStore>();
  final settings = context.read<AppSettings>();
  final pass = await _askPassphrase(
    context,
    title: 'Back up everything',
    message:
        'Passwords and keys are included only encrypted with a passphrase. '
        'You need it to restore them; it can\'t be recovered.',
    confirm: true,
    allowEmpty: true,
  );
  if (pass == null || !context.mounted) return;
  showSnack(context, 'Creating backup…');
  try {
    final text = await Backup.create(
      profiles: store.profiles,
      settings: settings.toBackup(),
      passphrase: pass,
    );
    final dir = await getTemporaryDirectory();
    final now = DateTime.now();
    final file = File('${dir.path}/mqtteye-backup-${Fmt.fileStamp(now)}.json');
    await file.writeAsString(text);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'MqttEye backup',
      ),
    );
  } catch (e) {
    if (context.mounted) showSnack(context, 'Backup failed: $e', error: true);
  }
}

/// Picks a backup file and restores it after confirmation.
Future<void> restoreBackup(BuildContext context) async {
  final store = context.read<ProfileStore>();
  final settings = context.read<AppSettings>();
  final picked = await FilePicker.pickFile(type: FileType.any);
  if (picked == null || !context.mounted) return;
  final BackupContents backup;
  try {
    backup = Backup.parse(utf8.decode(await picked.readAsBytes()));
  } catch (e) {
    if (context.mounted) {
      showSnack(context, e is FormatException ? e.message : '$e', error: true);
    }
    return;
  }
  if (!context.mounted) return;

  var secrets = const <String, Map<String, dynamic>>{};
  if (backup.hasSecrets) {
    while (true) {
      if (!context.mounted) return;
      final pass = await _askPassphrase(
        context,
        title: 'Backup passphrase',
        message:
            'Enter the passphrase used for this backup to restore '
            'passwords and keys.',
        allowEmpty: true,
      );
      if (pass == null || !context.mounted) return;
      if (pass.isEmpty) break; // restore without secrets
      try {
        secrets = await backup.decryptSecrets(pass);
        break;
      } on FormatException catch (e) {
        if (!context.mounted) return;
        showSnack(context, e.message, error: true);
      }
    }
  }
  if (!context.mounted) return;

  final connections = backup.connections(secrets);
  final existing = {for (final p in store.profiles) p.id};
  final replaced = connections.where((p) => existing.contains(p.id)).length;
  final ok = await confirm(
    context,
    title: 'Restore backup?',
    message: [
      '${connections.length} connection${connections.length == 1 ? '' : 's'}'
          '${backup.created == null ? '' : ' from ${Fmt.dateTime(backup.created!.toLocal()).substring(0, 16)}'}.',
      if (replaced > 0) '$replaced with the same ID will be replaced.',
      if (backup.hasSecrets && secrets.isEmpty)
        'Passwords and keys are not restored.',
      if (backup.settings.isNotEmpty) 'App settings are restored too.',
    ].join(' '),
    confirmLabel: 'Restore',
  );
  if (!ok || !context.mounted) return;
  for (final p in connections) {
    await store.save(p);
  }
  await settings.restoreBackup(backup.settings);
  if (context.mounted) {
    showSnack(context, 'Restored ${connections.length} connection(s)');
  }
}
