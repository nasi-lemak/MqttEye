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
import '../../l10n/l10n.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import 'diagnostics_screen.dart';
import 'profile_editor_screen.dart';
import 'qr_screens.dart';
import 'recordings_screen.dart';
import 'session_screen.dart';
import 'terms_screen.dart';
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
        title: const Text('MqttEye'),
        actions: [
          IconButton(
            tooltip: context.l10n.settings,
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: context.l10n.more,
            onSelected: (v) => switch (v) {
              'scan' => _scan(context),
              'file' => _importFile(context),
              'paste' => _import(context),
              _ => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => const RecordingsScreen(),
                ),
              ),
            },
            itemBuilder: (_) => [
              for (final (value, icon, label) in [
                ('recordings', Icons.folder_open, context.l10n.recordings),
                ('scan', Icons.qr_code_scanner, context.l10n.scanQrCode),
                ('file', Icons.file_open_outlined, context.l10n.importFile),
                ('paste', Icons.content_paste, context.l10n.pasteJson),
              ])
                PopupMenuItem(
                  value: value,
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(icon),
                    title: Text(label),
                  ),
                ),
            ],
          ),
        ],
      ),
      // The welcome page has its own button for this.
      floatingActionButton: profiles.isEmpty
          ? null
          : MediaQuery.sizeOf(context).height < 640
          // Small phones: don't cover the cards.
          ? FloatingActionButton(
              onPressed: () => _edit(context, null),
              tooltip: context.l10n.newConnection,
              child: const Icon(Icons.add),
            )
          : FloatingActionButton.extended(
              onPressed: () => _edit(context, null),
              icon: const Icon(Icons.add),
              label: Text(context.l10n.newConnection),
            ),
      body: profiles.isEmpty && store.unreadableProfiles == 0
          ? _Welcome(onAdd: () => _edit(context, null))
          : ReorderableListView.builder(
              padding: EdgeInsets.fromLTRB(12 + side, 8, 12 + side, 96),
              header: store.unstoredSecrets.isNotEmpty
                  ? StatusStrip(
                      icon: Icons.key_off_outlined,
                      color: context.colors.danger,
                      text: context.l10n.passwordsNotStored(
                        store.unstoredSecrets.length,
                      ),
                      action: TextButton(
                        onPressed: () => _resetSecrets(context, store),
                        child: Text(context.l10n.reset),
                      ),
                    )
                  : store.unreadableProfiles == 0
                  ? null
                  : StatusStrip(
                      icon: Icons.report_gmailerrorred,
                      color: context.colors.danger,
                      text: context.l10n.connectionsUnreadable(
                        store.unreadableProfiles,
                      ),
                      action: TextButton(
                        onPressed: () async {
                          final ok = await confirm(
                            context,
                            title: l10n.discardUnreadable,
                            message: l10n.discardUnreadableDetail,
                            confirmLabel: l10n.discard,
                          );
                          if (ok) await store.discardUnreadable();
                        },
                        child: Text(l10n.discard),
                      ),
                    ),
              itemCount: profiles.length,
              onReorderItem: store.reorder,
              footer: const _MoreWays(),
              itemBuilder: (context, i) => Padding(
                key: ValueKey(profiles[i].id),
                padding: const EdgeInsets.only(bottom: 10),
                child: _ProfileCard(profile: profiles[i]),
              ),
            ),
    );
  }

  static Future<void> _resetSecrets(
    BuildContext context,
    ProfileStore store,
  ) async {
    final ok = await confirm(
      context,
      title: context.l10n.resetSecureStorage,
      message: context.l10n.resetSecureStorageDetail,
      confirmLabel: context.l10n.reset,
    );
    if (!ok) return;
    final works = await store.resetSecrets();
    if (!works && context.mounted) {
      showSnack(context, context.l10n.secureStorageStillFails, error: true);
    }
  }

  static Future<void> _edit(BuildContext context, ConnectionProfile? p) =>
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ProfileEditorScreen(profile: p)),
      );

  static Future<void> _scan(BuildContext context) async {
    final r = await Navigator.push<ImportSummary>(
      context,
      MaterialPageRoute(builder: (_) => const ScanProfileScreen()),
    );
    if (r != null && context.mounted) await _showImported(context, r);
  }

  static Future<void> _import(BuildContext context) async {
    final controller = TextEditingController();
    final data = await Clipboard.getData('text/plain');
    final clip = data?.text?.trimLeft() ?? '';
    if (clip.startsWith('{') || clip.startsWith('[')) {
      controller.text = data!.text!;
    }
    if (!context.mounted) {
      controller.dispose();
      return;
    }
    final json = await showDialog<String>(
      context: context,
      builder: (ctx) => DisposeWith(
        controllers: [controller],
        child: AlertDialog(
          title: Text(ctx.l10n.importConnections),
          content: SizedBox(
            width: 480,
            child: TextField(
              controller: controller,
              maxLines: 10,
              decoration: InputDecoration(hintText: ctx.l10n.importHint),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(ctx.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, controller.text),
              child: Text(ctx.l10n.import),
            ),
          ],
        ),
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
        showSnack(context, l10n.couldNotRead(f.name, e), error: true);
      }
    }
  }

  static Future<void> _importText(BuildContext context, String json) async {
    try {
      final r = await context.read<ProfileStore>().import(json);
      if (context.mounted) await _showImported(context, r);
    } catch (e) {
      if (context.mounted) {
        showSnack(context, l10n.importFailed(e), error: true);
      }
    }
  }

  static Future<void> _showImported(
    BuildContext context,
    ImportSummary r,
  ) async {
    final what = r.source == 'MqttEye'
        ? context.l10n.importedCount(r.count)
        : context.l10n.importedCountFrom(r.count, r.source);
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
            child: Text(ctx.l10n.ok),
          ),
        ],
      ),
    );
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
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final noSecret = context.read<ProfileStore>().unreadableSecrets.contains(
      profile.id,
    );

    Widget content(SessionState state) => Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(context),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 4, color: Color(profile.color)),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          if (!profile.isDemo) ...[
                            Icon(
                              profile.protocol.isSecure
                                  ? Icons.lock_outline
                                  : Icons.no_encryption_outlined,
                              size: 14,
                              color: muted?.color,
                              semanticLabel: profile.protocol.isSecure
                                  ? l10n.encrypted
                                  : l10n.notEncrypted,
                            ),
                            const SizedBox(width: 6),
                          ],
                          Expanded(
                            child: Text(
                              profile.uri,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: muted,
                            ),
                          ),
                        ],
                      ),
                      ProfileFlags(profile: profile),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          StatusDot(state: state, size: 8),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              [
                                stateLabel(state),
                                if (session != null &&
                                    session.tree.topicCount > 0)
                                  l10n.topicCount(
                                    session.tree.topicCount,
                                    Fmt.compact(session.tree.topicCount),
                                  )
                                else if (profile.lastConnected != null &&
                                    state == SessionState.disconnected)
                                  l10n.lastUsed(
                                    Fmt.ago(
                                      profile.lastConnected!,
                                      DateTime.now(),
                                    ),
                                  ),
                                if (session != null &&
                                    session.automations.isNotEmpty)
                                  l10n.publishingAutomatically,
                                if (session?.isRecording ?? false)
                                  l10n.recordingState,
                              ].join(' · '),
                              style: muted,
                            ),
                          ),
                        ],
                      ),
                      if (session?.error case final error?
                          when state == SessionState.disconnected)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            error,
                            maxLines: 3,
                            overflow: TextOverflow.ellipsis,
                            style: muted?.copyWith(
                              color: context.colors.danger,
                            ),
                          ),
                        ),
                      if (noSecret)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            l10n.theSavedPasswordCouldNotBe,
                            style: muted?.copyWith(
                              color: context.colors.warning,
                            ),
                          ),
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
              what: l10n.connectionCopiedToClipboardWithoutSecrets,
            );
          case 'disconnect':
            await disconnectSafely(context, session!);
            if (session.state == SessionState.disconnected) {
              await manager.close(profile.id);
            }
          case 'delete':
            await _delete(context);
        }
      },
      itemBuilder: (_) => [
        if (!profile.isDemo) ...[
          PopupMenuItem(value: 'edit', child: Text(context.l10n.edit)),
          PopupMenuItem(
            value: 'diagnose',
            child: Text(context.l10n.checkConnection),
          ),
          PopupMenuItem(
            value: 'duplicate',
            child: Text(context.l10n.duplicate),
          ),
          PopupMenuItem(value: 'qr', child: Text(context.l10n.shareAsQr)),
          PopupMenuItem(value: 'export', child: Text(context.l10n.copyAsJson)),
        ],
        if (session != null && session.state != SessionState.disconnected)
          PopupMenuItem(
            value: 'disconnect',
            child: Text(context.l10n.disconnect),
          ),
        PopupMenuItem(value: 'delete', child: Text(context.l10n.delete)),
      ],
    );
  }

  Future<void> _delete(BuildContext context) async {
    final manager = context.read<SessionManager>();
    final store = context.read<ProfileStore>();
    final recordings = await manager.recordingsOf(profile);
    if (!context.mounted) return;
    var alsoRecordings = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(ctx.l10n.deleteConnectionTitle(profile.name)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(l10n.itsSettingsPasswordAndKeysDashboard),
                if (recordings.isNotEmpty)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: Text(
                      l10n.alsoDeleteRecordingRecordings(recordings.length),
                    ),
                    value: alsoRecordings,
                    onChanged: (v) => setState(() => alsoRecordings = v!),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.l10n.cancel),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.l10n.delete),
            ),
          ],
        ),
      ),
    );
    if (ok != true) return;
    await manager.forget(profile.id);
    await store.delete(profile.id);
    if (alsoRecordings) {
      for (final r in recordings) {
        if (await r.file.exists()) await r.file.delete();
      }
    }
  }

  void _open(BuildContext context) {
    final session = context.read<SessionManager>().sessionFor(profile);
    if (session.state == SessionState.disconnected) session.connect();
    openWorkspace(context, session);
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return CenteredList(
      padding: const EdgeInsets.fromLTRB(16, 32, 16, 32),
      children: [
        Text(context.l10n.welcomeTitle, style: theme.textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(
          context.l10n.welcomeMessage,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Align(
          alignment: Alignment.centerLeft,
          child: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add),
            label: Text(context.l10n.addConnection),
          ),
        ),
        const SizedBox(height: 16),
        const _MoreWays(),
      ],
    );
  }
}

/// The demo and the public test brokers.
class _MoreWays extends StatelessWidget {
  const _MoreWays();

  @override
  Widget build(BuildContext context) {
    final hasDemo = context.watch<ProfileStore>().profiles.any((p) => p.isDemo);
    return Column(
      children: [
        if (!hasDemo)
          ListTile(
            leading: const Icon(Icons.science_outlined),
            title: Text(context.l10n.demoTitle),
            subtitle: Text(context.l10n.demoHint),
            onTap: () => _demo(context),
          ),
        ListTile(
          leading: const Icon(Icons.public),
          title: Text(context.l10n.publicBrokers),
          subtitle: Text(context.l10n.publicBrokersHint),
          onTap: () => _public(context),
        ),
        ListTile(
          leading: const Icon(Icons.menu_book_outlined),
          title: Text(context.l10n.terms),
          subtitle: Text(context.l10n.termsHint),
          onTap: () => TermsScreen.open(context),
        ),
      ],
    );
  }

  Future<void> _demo(BuildContext context) async {
    final manager = context.read<SessionManager>();
    // This tile leaves the screen as soon as the demo is in the list.
    final navigator = Navigator.of(context);
    final demo = ConnectionProfile.demo();
    await context.read<ProfileStore>().save(demo);
    if (!navigator.mounted) return;
    final session = manager.sessionFor(demo);
    session.connect();
    await openWorkspace(navigator.context, session);
  }

  Future<void> _public(BuildContext context) async {
    final store = context.read<ProfileStore>();
    final p = await showModalBottomSheet<ConnectionProfile>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(l10n.theseAreRunByOtherCompanies),
            ),
            for (final b in ConnectionProfile.publicBrokers())
              ListTile(
                title: Text(b.name),
                subtitle: Text(b.uri),
                enabled: !store.profiles.any((e) => e.host == b.host),
                trailing: store.profiles.any((e) => e.host == b.host)
                    ? Text(l10n.added)
                    : const Icon(Icons.add),
                onTap: () => Navigator.pop(ctx, b),
              ),
          ],
        ),
      ),
    );
    if (p != null) await store.save(p);
  }
}
