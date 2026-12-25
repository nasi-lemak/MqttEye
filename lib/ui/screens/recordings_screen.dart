import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../models/connection_profile.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../../services/recorder.dart';
import '../../services/replay_player.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import 'export_screen.dart';
import 'session_screen.dart';
import '../../l10n/l10n.dart';

/// Lists recorded sessions.
class RecordingsScreen extends StatefulWidget {
  const RecordingsScreen({super.key});

  @override
  State<RecordingsScreen> createState() => _RecordingsScreenState();
}

class _RecordingsScreenState extends State<RecordingsScreen> {
  late Future<List<RecordingInfo>> _list = _load();

  Future<List<RecordingInfo>> _load() {
    final dir = context.read<SessionManager>().recordingsDir;
    return dir == null ? Future.value(const []) : RecordingReader.list(dir);
  }

  void _refresh() => setState(() => _list = _load());

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.recordings)),
      body: FutureBuilder<List<RecordingInfo>>(
        future: _list,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.fiber_manual_record_outlined,
              title: l10n.noRecordingsYet,
              message: l10n.openAConnectionAndChooseTools,
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final r = items[i];
              return ListTile(
                leading: Icon(
                  Icons.fiber_manual_record,
                  color: context.colors.danger,
                ),
                title: Text(r.connection.isEmpty ? r.name : r.connection),
                subtitle: Text(
                  l10n.msgs(
                    Fmt.dateTime(r.started).substring(0, 16),
                    r.duration == null ? '' : '${Fmt.duration(r.duration!)} · ',
                    r.messages,
                    PayloadCodec.formatBytes(r.bytes),
                  ),
                  style: theme.textTheme.bodySmall,
                ),
                onTap: () async {
                  await Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RecordingDetailScreen(info: r),
                    ),
                  );
                  _refresh();
                },
              );
            },
          );
        },
      ),
    );
  }
}

class RecordingDetailScreen extends StatefulWidget {
  const RecordingDetailScreen({super.key, required this.info});
  final RecordingInfo info;

  @override
  State<RecordingDetailScreen> createState() => _RecordingDetailScreenState();
}

class _RecordingDetailScreenState extends State<RecordingDetailScreen> {
  ReplayPlayer? _player;
  double _speed = 1;

  RecordingInfo get info => widget.info;

  @override
  void dispose() {
    _player?.stop();
    _player?.dispose();
    super.dispose();
  }

  Future<void> _open() async {
    final settings = context.read<AppSettings>();
    final session = BrokerSession(
      profile: ConnectionProfile(
        name: l10n.replay(info.connection),
        host: info.broker,
        subscriptions: [],
      ),
      historyPerTopic: settings.historyPerTopic,
      streamLimit: settings.streamLimit,
      isReplay: true,
    );
    await session.loadRecording(info.file);
    if (!mounted) {
      session.dispose();
      return;
    }
    await openWorkspace(context, session);
    session.dispose();
  }

  Future<void> _replayTo(BrokerSession target) async {
    final n = info.messages;
    final action = l10n.replayMessageMessages(n);
    if (!await mayPublish(
          context,
          target,
          action: action,
          note: l10n.theyArePublishedToOnTheir(target.profile.uri),
          confirmLabel: l10n.replay2,
        ) ||
        !mounted) {
      return;
    }
    final p = ReplayPlayer(file: info.file, target: target)..speed = _speed;
    setState(() => _player = p);
    p.addListener(() {
      if (mounted) setState(() {});
    });
    await p.start(confirmed: true);
    if (mounted) {
      showSnack(
        context,
        p.error ?? l10n.sentMessageMessagesTo(p.sent, target.profile.name),
        error: p.error != null,
      );
    }
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: l10n.deleteRecording,
      message: l10n.theFileWithMessageMessagesIs(info.messages),
      confirmLabel: l10n.delete,
      destructive: true,
    )) {
      return;
    }
    await info.file.delete();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final connected = context
        .watch<SessionManager>()
        .sessions
        .where((s) => s.isConnected)
        .toList();
    final p = _player;
    Widget row(String k, String v) => FactRow(k, v);

    return Scaffold(
      appBar: AppBar(
        title: Text(info.connection.isEmpty ? l10n.recording : info.connection),
        actions: [
          IconButton(
            tooltip: l10n.share,
            icon: const Icon(Icons.ios_share),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExportScreen(
                  source: ExportSource.recording(info),
                  formats: const [ExportFormat.recording],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: l10n.delete,
            icon: const Icon(Icons.delete_outline),
            onPressed: _delete,
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Column(
            children: [
              row(l10n.broker, info.broker),
              row(l10n.started, Fmt.dateTime(info.started)),
              if (info.duration != null)
                row(l10n.duration, Fmt.duration(info.duration!)),
              row(l10n.messages, '${info.messages}'),
              row(l10n.size, PayloadCodec.formatBytes(info.bytes)),
              row(l10n.filter, info.filter),
              row(l10n.fileLabel, info.name),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _open,
            icon: const Icon(Icons.account_tree_outlined),
            label: Text(l10n.openInExplorer),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          SectionHeader(
            l10n.replayToABroker,
            padding: const EdgeInsets.fromLTRB(0, 24, 0, 8),
          ),
          Text(
            l10n.rePublishesTheReceivedMessagesWith,
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final (label, v) in [
                ('1×', 1.0),
                ('10×', 10.0),
                ('100×', 100.0),
                (l10n.max, 0.0),
              ])
                ChoiceChip(
                  label: Text(label),
                  selected: _speed == v,
                  showCheckmark: false,
                  onSelected: p?.running ?? false
                      ? null
                      : (_) => setState(() => _speed = v),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (p != null && p.running) ...[
            LinearProgressIndicator(
              value: p.total == 0 ? null : p.sent / p.total,
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Text(l10n.sent2(p.sent, p.total)),
                const Spacer(),
                TextButton(
                  onPressed: p.paused ? p.resume : p.pause,
                  child: Text(p.paused ? l10n.resume : l10n.pause),
                ),
                TextButton(onPressed: p.stop, child: Text(l10n.stop)),
              ],
            ),
          ] else if (connected.isEmpty)
            Text(l10n.connectToABrokerFirstTo, style: theme.textTheme.bodySmall)
          else
            for (final s in connected)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.send_outlined),
                title: Text(l10n.replayTo(s.profile.name)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.profile.uri),
                    ConnectionFlags(session: s),
                  ],
                ),
                enabled: s.canPublish,
                onTap: () => _replayTo(s),
              ),
        ],
      ),
    );
  }
}
