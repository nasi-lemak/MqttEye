import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../models/mqtt_message.dart';
import '../../services/baseline_store.dart';
import '../../services/broker_session.dart';
import '../../services/session_manager.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/diff_view.dart';
import 'topic_detail_screen.dart';

/// Saved broker snapshots for one connection.
class BaselinesScreen extends StatefulWidget {
  const BaselinesScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  State<BaselinesScreen> createState() => _BaselinesScreenState();
}

class _BaselinesScreenState extends State<BaselinesScreen> {
  late final BaselineStore? _store = context.read<SessionManager>().baselines;
  late Future<List<BrokerSnapshot>> _list = _load();

  BrokerSession get session => widget.session;

  Future<List<BrokerSnapshot>> _load() =>
      _store?.list(session.profile.id) ?? Future.value(const []);

  Future<void> _take() async {
    final name = TextEditingController(
      text: 'Snapshot ${Fmt.dateTime(DateTime.now()).substring(0, 16)}',
    );
    final filter = TextEditingController(text: '#');
    var retainedOnly = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => DisposeWith(
        controllers: [name, filter],
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: const Text('Take snapshot'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: filter,
                  autocorrect: false,
                  decoration: const InputDecoration(
                    labelText: 'Topics',
                    helperText: 'A filter such as # or devices/#',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Retained topics only'),
                  subtitle: const Text('The broker\'s stored state'),
                  value: retainedOnly,
                  onChanged: (v) => setLocal(() => retainedOnly = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Save'),
              ),
            ],
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    final f = filter.text.trim().isEmpty ? '#' : filter.text.trim();
    if (TopicMatcher.validateFilter(f) case final err?) {
      showSnack(context, err, error: true);
      return;
    }
    final b = BrokerSnapshot.capture(
      name.text.trim().isEmpty ? 'Snapshot' : name.text.trim(),
      session.latestValues,
      filter: f,
      retainedOnly: retainedOnly,
    );
    await _store?.save(session.profile.id, b);
    if (!mounted) return;
    showSnack(context, 'Saved ${b.values.length} topic values');
    setState(() => _list = _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Snapshots')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _store == null ? null : _take,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: const Text('Take snapshot'),
      ),
      body: FutureBuilder<List<BrokerSnapshot>>(
        future: _list,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.compare_outlined,
              title: 'No snapshots yet',
              message:
                  'Save the value of every topic now, then come back after a '
                  'firmware update, config change or restart to see exactly '
                  'what changed, appeared or disappeared.',
            );
          }
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final b in items)
                ListTile(
                  leading: const Icon(Icons.photo_camera_back_outlined),
                  title: Text(b.name),
                  subtitle: Text(
                    '${Fmt.dateTime(b.created).substring(0, 16)} · '
                    '${b.values.length} topics · ${b.filter}',
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: IconButton(
                    tooltip: 'Delete',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (!await confirm(
                        context,
                        title: 'Delete "${b.name}"?',
                        confirmLabel: 'Delete',
                        destructive: true,
                      )) {
                        return;
                      }
                      await _store?.delete(b);
                      setState(() => _list = _load());
                    },
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          BaselineDiffScreen(session: session, baseline: b),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// What changed between a snapshot and now.
class BaselineDiffScreen extends StatelessWidget {
  const BaselineDiffScreen({
    super.key,
    required this.session,
    required this.baseline,
  });
  final BrokerSession session;
  final BrokerSnapshot baseline;

  Map<String, MqttMessageRecord> _now() => {
    for (final m in session.latestValues)
      if (TopicMatcher.matches(baseline.filter, m.topic)) m.topic: m,
  };

  static MqttMessageRecord _record(
    String topic,
    Uint8List payload,
    DateTime t,
  ) => MqttMessageRecord(
    id: 0,
    topic: topic,
    payload: payload,
    qos: 0,
    retain: false,
    timestamp: t,
  );

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text('Since ${baseline.name}')),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final now = _now();
          final diff = BaselineDiff.compare(baseline.values, {
            for (final e in now.entries) e.key: e.value.payload,
          });

          Widget preview(Uint8List bytes) => Text(
            PayloadCodec.preview(
              PayloadCodec.decode(bytes),
              bytes,
              maxLength: 80,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mono(
              context,
              size: 12,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );

          Widget title(String topic) => Text(
            session.label(topic),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTheme.mono(
              context,
              size: 13,
            ).copyWith(fontWeight: FontWeight.w600),
          );

          return CenteredList(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Tag(
                      '${diff.changed.length} changed',
                      color: context.colors.warning,
                    ),
                    Tag(
                      '${diff.added.length} new',
                      color: context.colors.success,
                    ),
                    Tag(
                      '${diff.removed.length} gone',
                      color: context.colors.danger,
                    ),
                    Tag('${diff.unchanged} unchanged'),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  'Compared with the latest value of each topic in the app. Topics '
                  'that haven\'t been received (or restored) since count as gone.',
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (diff.isEmpty)
                const SizedBox(
                  height: 260,
                  child: EmptyState(
                    icon: Icons.check_circle_outline,
                    title: 'Nothing changed',
                  ),
                ),
              if (diff.changed.isNotEmpty) const SectionHeader('Changed'),
              for (final t in diff.changed)
                ListTile(
                  leading: Icon(
                    Icons.change_circle_outlined,
                    color: context.colors.warning,
                  ),
                  title: title(t),
                  subtitle: preview(now[t]!.payload),
                  onTap: () => showModalBottomSheet(
                    context: context,
                    isScrollControlled: true,
                    showDragHandle: true,
                    useSafeArea: true,
                    builder: (ctx) => SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(t, style: AppTheme.mono(ctx, size: 13)),
                          const SizedBox(height: 12),
                          DiffView(
                            before: _record(
                              t,
                              baseline.values[t]!,
                              baseline.created,
                            ),
                            after: now[t]!,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (diff.added.isNotEmpty) const SectionHeader('New'),
              for (final t in diff.added)
                ListTile(
                  leading: Icon(
                    Icons.add_circle_outline,
                    color: context.colors.success,
                  ),
                  title: title(t),
                  subtitle: preview(now[t]!.payload),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) =>
                          TopicDetailScreen(session: session, topic: t),
                    ),
                  ),
                ),
              if (diff.removed.isNotEmpty) const SectionHeader('Gone'),
              for (final t in diff.removed)
                ListTile(
                  leading: Icon(
                    Icons.remove_circle_outline,
                    color: context.colors.danger,
                  ),
                  title: title(t),
                  subtitle: preview(baseline.values[t]!),
                ),
            ],
          );
        },
      ),
    );
  }
}
