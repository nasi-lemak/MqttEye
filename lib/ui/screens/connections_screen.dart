import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../models/connection_profile.dart';
import '../../services/broker_session.dart';
import '../../services/profile_store.dart';
import '../../services/session_manager.dart';
import '../widgets/common.dart';
import 'diagnostics_screen.dart';
import 'profile_editor_screen.dart';
import 'qr_screens.dart';
import 'recordings_screen.dart';
import 'session_screen.dart';
import 'settings_screen.dart';

class ConnectionsScreen extends StatelessWidget {
  const ConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.watch<ProfileStore>();
    context.watch<SessionManager>();
    final profiles = store.profiles;
    final width = MediaQuery.sizeOf(context).width;
    // Keep cards readable on tablets.
    final side = width > 900 ? (width - 900) / 2 : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.remove_red_eye_outlined),
            SizedBox(width: 10),
            Text('MqttEye', style: TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Import connections',
            icon: const Icon(Icons.download_outlined),
            onSelected: (v) => switch (v) {
              'scan' => _scan(context),
              'file' => _importFile(context),
              _ => _import(context),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'scan',
                child: ListTile(
                  leading: Icon(Icons.qr_code_scanner),
                  title: Text('Scan QR code'),
                ),
              ),
              PopupMenuItem(
                value: 'paste',
                child: ListTile(
                  leading: Icon(Icons.content_paste),
                  title: Text('Paste JSON'),
                ),
              ),
              PopupMenuItem(
                value: 'file',
                child: ListTile(
                  leading: Icon(Icons.file_open_outlined),
                  title: Text('Import file'),
                  subtitle: Text('MqttEye, MQTT Explorer or MQTTX'),
                ),
              ),
            ],
          ),
          IconButton(
            tooltip: 'Recordings',
            icon: const Icon(Icons.video_library_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RecordingsScreen()),
            ),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(context, null),
        icon: const Icon(Icons.add),
        label: const Text('New connection'),
      ),
      body: profiles.isEmpty
          ? _Welcome(onAdd: () => _edit(context, null))
          : ReorderableListView.builder(
              padding: EdgeInsets.fromLTRB(12 + side, 8, 12 + side, 96),
              itemCount: profiles.length,
              onReorderItem: store.reorder,
              footer: const _PublicBrokers(),
              itemBuilder: (context, i) => Padding(
                key: ValueKey(profiles[i].id),
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProfileCard(profile: profiles[i]),
              ),
            ),
    );
  }

  static Future<void> _edit(BuildContext context, ConnectionProfile? p) =>
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProfileEditorScreen(profile: p)),
      );

  static Future<void> _scan(BuildContext context) async {
    final n = await Navigator.push<int>(
      context,
      MaterialPageRoute(builder: (_) => const ScanProfileScreen()),
    );
    if (n != null && context.mounted) {
      showSnack(context, 'Imported $n connection(s)');
    }
  }

  static Future<void> _import(BuildContext context) async {
    final controller = TextEditingController();
    final data = await Clipboard.getData('text/plain');
    final clip = data?.text?.trimLeft() ?? '';
    if (clip.startsWith('{') || clip.startsWith('[')) {
      controller.text = data!.text!;
    }
    if (!context.mounted) return;
    final json = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import connections'),
        content: SizedBox(
          width: 480,
          child: TextField(
            controller: controller,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText:
                  'Paste exported MqttEye JSON, MQTT Explorer settings.json '
                  'or an MQTTX export',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, controller.text),
            child: const Text('Import'),
          ),
        ],
      ),
    );
    if (json == null || json.trim().isEmpty || !context.mounted) return;
    await _importText(context, json);
  }

  static Future<void> _importFile(BuildContext context) async {
    final f = await FilePicker.pickFile(type: FileType.any);
    if (f == null || !context.mounted) return;
    try {
      final text = utf8.decode(await f.readAsBytes());
      if (context.mounted) await _importText(context, text);
    } catch (e) {
      if (context.mounted) {
        showSnack(context, 'Could not read ${f.name}: $e', error: true);
      }
    }
  }

  static Future<void> _importText(BuildContext context, String json) async {
    try {
      final r = await context.read<ProfileStore>().import(json);
      if (!context.mounted) return;
      final what =
          'Imported ${r.count} connection(s)'
          '${r.source == 'MqttEye' ? '' : ' from ${r.source}'}';
      if (r.notes.isEmpty) {
        showSnack(context, what);
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(what),
          content: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final n in r.notes)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text('• $n'),
                  ),
              ],
            ),
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e) {
      if (context.mounted) showSnack(context, 'Import failed: $e', error: true);
    }
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});
  final ConnectionProfile profile;

  @override
  Widget build(BuildContext context) {
    final manager = context.read<SessionManager>();
    final session = manager.existing(profile.id);
    final theme = Theme.of(context);

    Widget content(SessionState state) => Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: Color(profile.color)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              profile.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          Tag('MQTT ${profile.version.label}'),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        profile.uri,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          StatusDot(state: state, size: 8),
                          const SizedBox(width: 6),
                          Text(
                            stateLabel(state),
                            style: theme.textTheme.labelSmall,
                          ),
                          if (session != null &&
                              session.tree.topicCount > 0) ...[
                            const SizedBox(width: 12),
                            Text(
                              '${Fmt.compact(session.tree.topicCount)} topics · '
                              '${Fmt.compact(session.stats.messagesIn)} msgs',
                              style: theme.textTheme.labelSmall,
                            ),
                          ] else if (profile.lastConnected != null &&
                              state == SessionState.disconnected) ...[
                            const SizedBox(width: 12),
                            Text(
                              'Last used ${Fmt.ago(profile.lastConnected!, DateTime.now())}',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              _menu(context, session),
            ],
          ),
        ),
      ),
    );

    if (session == null) return content(SessionState.disconnected);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) => content(session.state),
    );
  }

  Widget _menu(BuildContext context, BrokerSession? session) {
    return PopupMenuButton<String>(
      onSelected: (v) async {
        final store = context.read<ProfileStore>();
        final manager = context.read<SessionManager>();
        switch (v) {
          case 'edit':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ProfileEditorScreen(profile: profile),
              ),
            );
          case 'diagnose':
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DiagnosticsScreen(profile: profile),
              ),
            );
          case 'duplicate':
            store.save(profile.copy(newIdentity: true));
          case 'qr':
            await showProfileQr(context, profile);
          case 'export':
            await copyToClipboard(
              context,
              store.exportJson([profile]),
              what: 'Connection copied to clipboard (without secrets)',
            );
          case 'disconnect':
            manager.close(profile.id);
          case 'delete':
            final ok = await confirm(
              context,
              title: 'Delete "${profile.name}"?',
              confirmLabel: 'Delete',
              destructive: true,
            );
            if (ok) {
              await manager.forget(profile.id);
              await store.delete(profile.id);
            }
        }
      },
      itemBuilder: (_) => [
        const PopupMenuItem(value: 'edit', child: Text('Edit')),
        const PopupMenuItem(value: 'diagnose', child: Text('Check connection')),
        const PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
        const PopupMenuItem(value: 'qr', child: Text('Share as QR code')),
        const PopupMenuItem(value: 'export', child: Text('Copy as JSON')),
        if (session != null && session.state != SessionState.disconnected)
          const PopupMenuItem(value: 'disconnect', child: Text('Disconnect')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }

  void _open(BuildContext context) {
    final session = context.read<SessionManager>().sessionFor(profile);
    if (session.state == SessionState.disconnected) session.connect();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => SessionScreen(session: session)),
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 96),
      children: [
        EmptyState(
          icon: Icons.hub_outlined,
          title: 'Explore your MQTT broker',
          message:
              'Add a connection to browse topics as a live tree, inspect and '
              'chart payloads, diff changes and publish test messages.',
          action: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: const Text('Add connection'),
          ),
        ),
        const _PublicBrokers(),
      ],
    );
  }
}

class _PublicBrokers extends StatelessWidget {
  const _PublicBrokers();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Try a public test broker',
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in ConnectionProfile.publicBrokers())
                ActionChip(
                  avatar: CircleAvatar(
                    backgroundColor: Color(p.color),
                    radius: 6,
                  ),
                  label: Text(p.name),
                  onPressed: () async {
                    final store = context.read<ProfileStore>();
                    if (store.profiles.any((e) => e.host == p.host)) {
                      showSnack(context, '${p.host} is already in your list');
                      return;
                    }
                    await store.save(p);
                  },
                ),
            ],
          ),
        ],
      ),
    );
  }
}
