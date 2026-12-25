import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../models/connection_profile.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/recorder.dart';
import '../../services/replay_player.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/publish_safety.dart';
import 'session_screen.dart';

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
      appBar: AppBar(title: const Text('Recordings')),
      body: FutureBuilder<List<RecordingInfo>>(
        future: _list,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.fiber_manual_record_outlined,
              title: 'No recordings yet',
              message:
                  'Open a connection and choose Tools, Record messages. The '
                  'traffic is saved to a file that you can look through, '
                  'share or replay to a broker later.',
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
                  '${Fmt.dateTime(r.started).substring(0, 16)} · '
                  '${r.duration == null ? '' : '${Fmt.duration(r.duration!)} · '}'
                  '${r.messages} msgs · ${PayloadCodec.formatBytes(r.bytes)}',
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
        name: 'Replay · ${info.connection}',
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
    final action = 'Replay $n message${n == 1 ? '' : 's'}?';
    if (!await mayPublish(context, target, action: action, automated: false) ||
        !mounted) {
      return;
    }
    if (!target.profile.production &&
        !await confirm(
          context,
          title: action,
          message:
              'They are published to ${target.profile.name} '
              '(${target.profile.uri}) on their original topics, including '
              'retained ones. Devices listening there may react.',
          confirmLabel: 'Replay',
        )) {
      return;
    }
    if (!mounted) return;
    final p = ReplayPlayer(file: info.file, target: target)..speed = _speed;
    setState(() => _player = p);
    p.addListener(() {
      if (mounted) setState(() {});
    });
    await p.start(confirmed: true);
    if (mounted) {
      showSnack(
        context,
        p.error ?? 'Sent ${p.sent} messages to ${target.profile.name}',
        error: p.error != null,
      );
    }
  }

  Future<void> _delete() async {
    if (!await confirm(
      context,
      title: 'Delete recording?',
      message: 'The file with ${info.messages} messages is removed for good.',
      confirmLabel: 'Delete',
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
        title: Text(info.connection.isEmpty ? 'Recording' : info.connection),
        actions: [
          IconButton(
            tooltip: 'Share',
            icon: const Icon(Icons.ios_share),
            onPressed: () => SharePlus.instance.share(
              ShareParams(
                files: [
                  XFile(info.file.path, mimeType: 'application/x-ndjson'),
                ],
                subject: 'MqttEye recording – ${info.connection}',
              ),
            ),
          ),
          IconButton(
            tooltip: 'Delete',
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
              row('Broker', info.broker),
              row('Started', Fmt.dateTime(info.started)),
              if (info.duration != null)
                row('Duration', Fmt.duration(info.duration!)),
              row('Messages', '${info.messages}'),
              row('Size', PayloadCodec.formatBytes(info.bytes)),
              row('Filter', info.filter),
              row('File', info.name),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _open,
            icon: const Icon(Icons.account_tree_outlined),
            label: const Text('Open in explorer'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
          const SectionHeader(
            'Replay to a broker',
            padding: EdgeInsets.fromLTRB(0, 24, 0, 8),
          ),
          Text(
            'Re-publishes the received messages with their original timing to '
            'a connected broker (topics, QoS and retain flags are kept). '
            'Stops when you leave this screen.',
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            children: [
              for (final (label, v) in const [
                ('1×', 1.0),
                ('10×', 10.0),
                ('100×', 100.0),
                ('Max', 0.0),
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
                Text('${p.sent} / ${p.total} sent'),
                const Spacer(),
                TextButton(
                  onPressed: p.paused ? p.resume : p.pause,
                  child: Text(p.paused ? 'Resume' : 'Pause'),
                ),
                TextButton(onPressed: p.stop, child: const Text('Stop')),
              ],
            ),
          ] else if (connected.isEmpty)
            Text(
              'Connect to a broker first to replay into it.',
              style: theme.textTheme.bodySmall,
            )
          else
            for (final s in connected)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.send_outlined),
                title: Text('Replay to ${s.profile.name}'),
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
