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
import 'backup_ui.dart';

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
      appBar: AppBar(title: const Text('Settings')),
      body: CenteredList(
        children: [
          const SectionHeader('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(
                  value: ThemeMode.system,
                  icon: Icon(Icons.brightness_auto),
                  label: Text('System'),
                ),
                ButtonSegment(
                  value: ThemeMode.light,
                  icon: Icon(Icons.light_mode),
                  label: Text('Light'),
                ),
                ButtonSegment(
                  value: ThemeMode.dark,
                  icon: Icon(Icons.dark_mode),
                  label: Text('Dark'),
                ),
              ],
              selected: {s.themeMode},
              onSelectionChanged: (v) => s.themeMode = v.first,
            ),
          ),
          SwitchListTile(
            title: const Text('Highlight updates'),
            subtitle: const Text('Flash topics in the tree when they change'),
            value: s.highlightUpdates,
            onChanged: (v) => s.highlightUpdates = v,
          ),
          SwitchListTile(
            title: const Text('Readable timestamps'),
            subtitle: const Text(
              'Show the date next to numbers that look like Unix timestamps',
            ),
            value: s.showDates,
            onChanged: (v) => s.showDates = v,
          ),
          SwitchListTile(
            title: const Text(r'Show $SYS topics'),
            subtitle: const Text('Broker statistics topics in the tree'),
            value: s.showSysTopics,
            onChanged: (v) => s.showSysTopics = v,
          ),
          ListTile(
            title: const Text('Default payload view'),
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
          const SectionHeader('Connection'),
          SwitchListTile(
            title: const Text('Keep screen on'),
            subtitle: const Text('While a broker session is open'),
            value: s.keepScreenOn,
            onChanged: (v) => s.keepScreenOn = v,
          ),
          if (BackgroundConnection.isSupported)
            SwitchListTile(
              title: const Text('Stay connected in background'),
              subtitle: const Text(
                'Keeps receiving while the app is in the background, with an '
                'ongoing notification. Uses more battery.',
              ),
              value: s.backgroundConnection,
              onChanged: (v) => s.backgroundConnection = v,
            )
          else
            const ListTile(
              title: Text('Background connection'),
              subtitle: Text(
                'iOS pauses apps in the background, so connections close '
                'and reconnect automatically when you return.',
              ),
            ),
          const SectionHeader('Privacy'),
          if (_lock(context) case final lock?) ...[
            ListenableBuilder(
              listenable: lock,
              builder: (context, _) => SwitchListTile(
                title: const Text('App lock'),
                subtitle: const Text(
                  'Ask for fingerprint, face or screen lock to open MqttEye. '
                  'Off by default.',
                ),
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
                title: const Text('Lock again after'),
                subtitle: const Text('Time in the background before it locks'),
                trailing: DropdownButton<int>(
                  value: s.appLockGraceSeconds,
                  underline: const SizedBox.shrink(),
                  items: [
                    for (final (sec, label) in const [
                      (0, 'Immediately'),
                      (60, '1 min'),
                      (300, '5 min'),
                      (900, '15 min'),
                    ])
                      DropdownMenuItem(value: sec, child: Text(label)),
                  ],
                  onChanged: (v) => s.appLockGraceSeconds = v!,
                ),
              ),
          ],
          SwitchListTile(
            title: const Text('Hide content in the app switcher'),
            subtitle: Text(
              defaultTargetPlatform == TargetPlatform.iOS
                  ? 'Shows a blank page there. Screenshots stay possible.'
                  : 'Also blocks screenshots and screen sharing.',
            ),
            value: s.hideContent,
            onChanged: (v) => s.hideContent = v,
          ),
          SwitchListTile(
            title: const Text('Street images in the map'),
            subtitle: const Text(
              'From openstreetmap.org, which sees the area you look at',
            ),
            value: s.mapImages,
            onChanged: (v) => s.mapImages = v,
          ),
          SwitchListTile(
            title: const Text('Remember last values'),
            subtitle: const Text(
              'Keeps the latest value of every topic on this device, to show '
              'it right after opening the app. Turning this off deletes them.',
            ),
            value: s.rememberValues,
            onChanged: (v) => s.rememberValues = v,
          ),
          const _SavedData(),
          const SectionHeader('Memory'),
          ListTile(
            title: const Text('History per topic'),
            subtitle: const Text('Messages kept for history, charts & diffs'),
            trailing: DropdownButton<int>(
              value: s.historyPerTopic,
              underline: const SizedBox.shrink(),
              items: [
                for (final n in const [20, 50, 100, 200, 500, 1000, 2000])
                  DropdownMenuItem(value: n, child: Text('$n')),
              ],
              onChanged: (v) => s.historyPerTopic = v!,
            ),
          ),
          ListTile(
            title: const Text('Dashboard history'),
            subtitle: const Text(
              'How far back value, gauge and chart tiles remember (up to '
              '10,000 points per topic), kept across restarts',
            ),
            trailing: DropdownButton<int>(
              value: s.chartHistoryHours,
              underline: const SizedBox.shrink(),
              items: [
                for (final (h, label) in const [
                  (0, 'Off'),
                  (6, '6 h'),
                  (24, '24 h'),
                  (72, '3 days'),
                ])
                  DropdownMenuItem(value: h, child: Text(label)),
              ],
              onChanged: (v) => s.chartHistoryHours = v!,
            ),
          ),
          ListTile(
            title: const Text('Stream buffer'),
            subtitle: const Text('Messages kept in the live stream'),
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
          const SectionHeader('Safety'),
          SwitchListTile(
            title: const Text('Confirm destructive actions'),
            subtitle: const Text(
              'Ask before deleting retained messages or clearing data',
            ),
            value: s.confirmDestructive,
            onChanged: (v) => s.confirmDestructive = v,
          ),
          const SectionHeader('Backup and export'),
          ListTile(
            leading: const Icon(Icons.backup_outlined),
            title: const Text('Back up everything'),
            subtitle: const Text(
              'Connections, dashboards, rules and settings in one file; '
              'passwords only encrypted with a passphrase',
            ),
            onTap: () => createBackup(context),
          ),
          ListTile(
            leading: const Icon(Icons.settings_backup_restore),
            title: const Text('Restore from backup'),
            subtitle: const Text('For example on a new phone'),
            onTap: () => restoreBackup(context),
          ),
          ListTile(
            leading: const Icon(Icons.upload_outlined),
            title: const Text('Export all connections'),
            subtitle: const Text('Copies JSON to the clipboard (no passwords)'),
            onTap: () {
              final store = context.read<ProfileStore>();
              copyToClipboard(
                context,
                store.exportJson(store.profiles),
                what: '${store.profiles.length} connection(s) copied',
              );
            },
          ),
          const SectionHeader('About'),
          const ListTile(
            leading: Icon(Icons.info_outline),
            title: Text('MqttEye'),
            subtitle: Text(
              'MQTT 3.1.1 and 5.0 over TCP, TLS and WebSockets. No account, no '
              'analytics: the app talks only to the brokers you add, and to '
              'openstreetmap.org if you allow map images.',
            ),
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
                    ? 'Nothing stored'
                    : '${PayloadCodec.formatBytes(bytes)} on this device',
              ),
              trailing: TextButton(
                onPressed: (bytes ?? 0) == 0
                    ? null
                    : () async {
                        if (!await confirm(
                          context,
                          title: 'Delete ${title.toLowerCase()}?',
                          message:
                              'For all connections. This cannot be undone.',
                          confirmLabel: 'Delete',
                          destructive: true,
                        )) {
                          return;
                        }
                        await delete();
                        if (mounted) setState(() => _use = _load());
                      },
                child: const Text('Delete'),
              ),
            );
        return Column(
          children: [
            row('Last values', u?.values, manager.deleteSavedValues),
            row('Snapshots', u?.snapshots, manager.deleteAllSnapshots),
            row('Recordings', u?.recordings, manager.deleteAllRecordings),
          ],
        );
      },
    );
  }
}
