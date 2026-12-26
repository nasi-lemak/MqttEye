import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/payload_codec.dart';
import '../../services/app_lock.dart';
import '../../services/app_settings.dart';
import '../../services/keep_alive.dart';
import '../../services/profile_store.dart';
import '../../services/session_manager.dart';
import '../widgets/common.dart';
import 'terms_screen.dart';
import 'backup_ui.dart';
import '../../l10n/l10n.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  /// The app lock, when the app provides one (not in isolated tests).
  static AppLock? _lock(BuildContext context) {
    try {
      return context.read<AppLock>();
    } on ProviderNotFoundException {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppSettings>();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: CenteredList(
        children: [
          SectionHeader(l10n.appearance),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              // Room for the words, also in Malay at 320 dp.
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: ThemeMode.system,
                  label: Text(l10n.system),
                ),
                ButtonSegment(value: ThemeMode.light, label: Text(l10n.light)),
                ButtonSegment(value: ThemeMode.dark, label: Text(l10n.dark)),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => s.themeMode = v.first,
            ),
          ),
          ListTile(
            title: Text(l10n.language),
            subtitle: Text(appLanguages[s.language] ?? l10n.languageSystem),
            onTap: () => _pickLanguage(context, s),
          ),
          SwitchListTile(
            title: Text(l10n.highlightUpdates),
            subtitle: Text(l10n.flashTopicsInTheTreeWhen),
            value: s.highlightUpdates,
            onChanged: (v) => s.highlightUpdates = v,
          ),
          SwitchListTile(
            title: Text(l10n.compactRows),
            subtitle: Text(l10n.compactRowsHint),
            value: s.compact,
            onChanged: (v) => s.compact = v,
          ),
          SwitchListTile(
            title: Text(l10n.moreContrast),
            subtitle: Text(l10n.moreContrastHint),
            value: s.contrast,
            onChanged: (v) => s.contrast = v,
          ),
          SwitchListTile(
            title: Text(l10n.readableTimestamps),
            subtitle: Text(l10n.showTheDateNextToNumbers),
            value: s.showDates,
            onChanged: (v) => s.showDates = v,
          ),
          SwitchListTile(
            title: Text(l10n.showSysTopics),
            subtitle: Text(l10n.brokerStatisticsTopicsInTheTree),
            value: s.showSysTopics,
            onChanged: (v) => s.showSysTopics = v,
          ),
          ListTile(
            title: Text(l10n.defaultPayloadView),
            trailing: DropdownButton<PayloadFormat>(
              value: s.defaultFormat,
              underline: const SizedBox.shrink(),
              items: [
                for (final f in PayloadFormat.values)
                  DropdownMenuItem(value: f, child: Text(f.label)),
              ],
              onChanged: (v) => s.defaultFormat = v!,
            ),
          ),
          SectionHeader(l10n.connection),
          SwitchListTile(
            title: Text(l10n.keepScreenOn),
            subtitle: Text(l10n.whileABrokerSessionIsOpen),
            value: s.keepScreenOn,
            onChanged: (v) => s.keepScreenOn = v,
          ),
          if (BackgroundConnection.isSupported)
            SwitchListTile(
              title: Text(l10n.stayConnectedInBackground),
              subtitle: Text(l10n.keepsReceivingWhileTheAppIs),
              value: s.backgroundConnection,
              onChanged: (v) => s.backgroundConnection = v,
            )
          else
            ListTile(
              title: Text(l10n.backgroundConnection),
              subtitle: Text(l10n.iosPausesAppsInTheBackground),
            ),
          SectionHeader(l10n.privacy),
          if (_lock(context) case final lock?) ...[
            ListenableBuilder(
              listenable: lock,
              builder: (context, _) => SwitchListTile(
                title: Text(l10n.appLock),
                subtitle: Text(l10n.askForFingerprintFaceOrScreen),
                value: s.appLock,
                onChanged: (v) async {
                  if (!v) {
                    lock.disable();
                    return;
                  }
                  final err = await lock.enable();
                  if (err != null && context.mounted) {
                    showSnack(context, err, error: true);
                  }
                },
              ),
            ),
            if (s.appLock)
              ListTile(
                title: Text(l10n.lockAgainAfter),
                subtitle: Text(l10n.timeInTheBackgroundBeforeIt),
                trailing: DropdownButton<int>(
                  value: s.appLockGraceSeconds,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final (sec, label) in [
                      (0, l10n.immediately),
                      (60, l10n.min3),
                      (300, l10n.min2),
                      (900, l10n.n15Min),
                    ])
                      DropdownMenuItem(value: sec, child: Text(label)),
                  ],
                  onChanged: (v) => s.appLockGraceSeconds = v!,
                ),
              ),
          ],
          SwitchListTile(
            title: Text(l10n.hideContentInTheAppSwitcher),
            subtitle: Text(
              defaultTargetPlatform == TargetPlatform.iOS
                  ? l10n.showsABlankPageThereScreenshots
                  : l10n.alsoBlocksScreenshotsAndScreenSharing,
            ),
            value: s.hideContent,
            onChanged: (v) => s.hideContent = v,
          ),
          SwitchListTile(
            title: Text(l10n.streetImagesInTheMap),
            subtitle: Text(l10n.fromOpenstreetmapOrgWhichSeesThe),
            value: s.mapImages,
            onChanged: (v) => s.mapImages = v,
          ),
          SwitchListTile(
            title: Text(l10n.rememberLastValues),
            subtitle: Text(l10n.keepsTheLatestValueOfEvery),
            value: s.rememberValues,
            onChanged: (v) => s.rememberValues = v,
          ),
          const _SavedData(),
          SectionHeader(l10n.memory),
          ListTile(
            title: Text(l10n.historyPerTopic),
            subtitle: Text(l10n.messagesKeptForHistoryChartsDiffs),
            trailing: DropdownButton<int>(
              value: s.historyPerTopic,
              underline: const SizedBox.shrink(),
              items: [
                for (final n in const [
                  20, 50, 100, 200, 500, 1000, 2000, 5000, 10000, //
                ])
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (v) => s.historyPerTopic = v!,
            ),
          ),
          ListTile(
            title: Text(l10n.dashboardHistory),
            subtitle: Text(l10n.howFarBackValueGaugeAnd),
            trailing: DropdownButton<int>(
              value: s.chartHistoryHours,
              underline: const SizedBox.shrink(),
              items: [
                for (final (h, label) in [
                  (0, l10n.off),
                  (6, '6 h'),
                  (24, '24 h'),
                  (72, l10n.days),
                ])
                  DropdownMenuItem(value: h, child: Text(label)),
              ],
              onChanged: (v) => s.chartHistoryHours = v!,
            ),
          ),
          ListTile(
            title: Text(l10n.streamBuffer),
            subtitle: Text(l10n.messagesKeptInTheLiveStream),
            trailing: DropdownButton<int>(
              value: s.streamLimit,
              underline: const SizedBox.shrink(),
              items: [
                for (final n in const [
                  500,
                  1000,
                  2000,
                  5000,
                  10000,
                  20000,
                  50000,
                ])
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (v) => s.streamLimit = v!,
            ),
          ),
          SectionHeader(l10n.safety),
          SwitchListTile(
            title: Text(l10n.confirmDestructiveActions),
            subtitle: Text(l10n.askBeforeDeletingRetainedMessagesOr),
            value: s.confirmDestructive,
            onChanged: (v) => s.confirmDestructive = v,
          ),
          SectionHeader(l10n.backupAndExport),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: Text(l10n.backUpEverything),
            subtitle: Text(l10n.connectionsDashboardsRulesAndSettingsIn),
            onTap: () => createBackup(context),
          ),
          ListTile(
            leading: const Icon(Icons.settings_backup_restore),
            title: Text(l10n.restoreFromBackup),
            subtitle: Text(l10n.forExampleOnANewPhone),
            onTap: () => restoreBackup(context),
          ),
          ListTile(
            leading: const Icon(Icons.upload_outlined),
            title: Text(l10n.exportAllConnections),
            subtitle: Text(l10n.exportContents),
            onTap: () {
              final store = context.read<ProfileStore>();
              copyToClipboard(
                context,
                store.exportJson(store.profiles),
                what: l10n.connectionConnectionsCopied(store.profiles.length),
              );
            },
          ),
          SectionHeader(l10n.about),
          ListTile(
            leading: const Icon(Icons.menu_book_outlined),
            title: Text(l10n.terms),
            subtitle: Text(l10n.termsHint),
            onTap: () => TermsScreen.open(context),
          ),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('MqttEye'),
            subtitle: Text(l10n.mqttAndOverTcpTlsAnd),
            onTap: () =>
                showLicensePage(context: context, applicationName: 'MqttEye'),
          ),
        ],
      ),
    );
  }
}

/// Sizes of what the app keeps in files, with a way to delete each.
class _SavedData extends StatefulWidget {
  const _SavedData();

  @override
  State<_SavedData> createState() => _SavedDataState();
}

class _SavedDataState extends State<_SavedData> {
  late Future<({int values, int snapshots, int recordings})> _use = _load();

  Future<({int values, int snapshots, int recordings})> _load() =>
      context.read<SessionManager>().storageUse();

  @override
  Widget build(BuildContext context) {
    final manager = context.read<SessionManager>();
    return FutureBuilder(
      future: _use,
      builder: (context, snap) {
        final u = snap.data;
        Widget row(String title, int? bytes, Future<void> Function() delete) =>
            ListTile(
              title: Text(title),
              subtitle: Text(
                bytes == null
                    ? '…'
                    : bytes == 0
                    ? l10n.nothingStored
                    : l10n.onThisDevice(PayloadCodec.formatBytes(bytes)),
              ),
              trailing: TextButton(
                onPressed: (bytes ?? 0) == 0
                    ? null
                    : () async {
                        if (!await confirm(
                          context,
                          title: l10n.delete4(title.toLowerCase()),
                          message: l10n.forAllConnectionsThisCannotBe,
                          confirmLabel: l10n.delete,
                          destructive: true,
                        )) {
                          return;
                        }
                        await delete();
                        if (mounted) setState(() => _use = _load());
                      },
                child: Text(l10n.delete),
              ),
            );
        return Column(
          children: [
            row(l10n.lastValues, u?.values, manager.deleteSavedValues),
            row(l10n.snapshots, u?.snapshots, manager.deleteAllSnapshots),
            row(l10n.recordings, u?.recordings, manager.deleteAllRecordings),
          ],
        );
      },
    );
  }
}

Future<void> _pickLanguage(BuildContext context, AppSettings settings) async {
  final choice = await showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(l10n.language),
      children: [
        RadioGroup<String>(
          groupValue: appLanguages.containsKey(settings.language)
              ? settings.language
              : '',
          onChanged: (v) => Navigator.pop(context, v),
          child: Column(
            children: [
              RadioListTile(value: '', title: Text(l10n.languageSystem)),
              for (final e in appLanguages.entries)
                RadioListTile(value: e.key, title: Text(e.value)),
            ],
          ),
        ),
      ],
    ),
  );
  if (choice != null) settings.language = choice;
}
