import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/formatters.dart';
import '../../services/app_settings.dart';
import '../../services/backup.dart';
import '../../services/exporter.dart';
import '../../services/profile_store.dart';
import '../widgets/common.dart';
import '../../l10n/l10n.dart';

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
                decoration: InputDecoration(labelText: l10n.passphrase),
              ),
              if (confirm)
                TextField(
                  controller: b,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: l10n.repeatPassphrase,
                    errorText: error,
                  ),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.cancel),
            ),
            if (allowEmpty)
              TextButton(
                onPressed: () => Navigator.pop(ctx, ''),
                child: Text(
                  confirm ? l10n.withoutPasswords : l10n.skipPasswords,
                ),
              ),
            FilledButton(
              onPressed: () {
                if (a.text.isEmpty) {
                  setLocal(() => error = l10n.enterAPassphrase);
                  return;
                }
                if (confirm && a.text.length < 10) {
                  setLocal(() => error = l10n.passphraseTooShort);
                  return;
                }
                if (confirm && a.text != b.text) {
                  setLocal(() => error = l10n.thePassphrasesDiffer);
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

/// Deriving the key takes some seconds on a phone.
Future<T> _busy<T>(
  BuildContext context,
  String text,
  Future<T> Function() work,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 24,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(width: 16),
            Expanded(child: Text(text)),
          ],
        ),
      ),
    ),
  );
  try {
    return await work();
  } finally {
    if (navigator.mounted) navigator.pop();
  }
}

/// Creates a backup file and opens the share sheet to save it.
Future<void> createBackup(BuildContext context) async {
  final store = context.read<ProfileStore>();
  final settings = context.read<AppSettings>();
  final pass = await _askPassphrase(
    context,
    title: l10n.backUpEverything,
    message: l10n.backupContents,
    confirm: true,
    allowEmpty: true,
  );
  if (pass == null || !context.mounted) return;
  try {
    final text = await _busy(
      context,
      l10n.creatingBackup,
      () => Backup.create(
        profiles: store.profiles,
        settings: settings.toBackup(),
        passphrase: pass,
      ),
    );
    final dir = await Exporter.directory();
    final now = DateTime.now();
    final file = File('${dir.path}/mqtteye-backup-${Fmt.fileStamp(now)}.json');
    await file.writeAsString(text);
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: l10n.mqtteyeBackup,
      ),
    );
  } catch (e) {
    if (context.mounted) showSnack(context, l10n.backupFailed(e), error: true);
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
        title: l10n.backupPassphrase,
        message: l10n.enterThePassphraseUsedForThis,
        allowEmpty: true,
      );
      if (pass == null || !context.mounted) return;
      if (pass.isEmpty) break; // restore without secrets
      try {
        secrets = await _busy(
          context,
          l10n.checkingPassphrase,
          () => backup.decryptSecrets(pass),
        );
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
    title: l10n.restoreBackup,
    message: [
      l10n.connectionConnectionsFrom(
        connections.length,
        backup.created == null
            ? 'none'
            : Fmt.dateTime(backup.created!.toLocal()).substring(0, 16),
      ),
      if (replaced > 0) l10n.withTheSameIdWillBe(replaced),
      if (secrets.isEmpty)
        replaced > 0
            ? l10n.passwordsAndKeysAreKept
            : l10n.passwordsAndKeysAreNotRestored,
      if (backup.settings.isNotEmpty) l10n.appSettingsAreRestoredToo,
    ].join(' '),
    confirmLabel: l10n.restore,
  );
  if (!ok || !context.mounted) return;
  for (final p in connections) {
    await store.restore(p, withSecrets: secrets.containsKey(p.id));
  }
  await settings.restoreBackup(backup.settings);
  if (context.mounted) {
    showSnack(context, l10n.restoredConnectionConnections(connections.length));
  }
}
