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
import '../../l10n/l10n.dart';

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
      text: l10n.snapshot(Fmt.dateTime(DateTime.now()).substring(0, 16)),
    );
    final filter = TextEditingController(text: '#');
    var retainedOnly = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => DisposeWith(
        controllers: [name, filter],
        child: StatefulBuilder(
          builder: (ctx, setLocal) => AlertDialog(
            title: Text(l10n.takeSnapshot),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: InputDecoration(labelText: l10n.name),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: filter,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: l10n.tabTopics,
                    helperText: l10n.aFilterSuchAsOrDevices,
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(l10n.retainedTopicsOnly),
                  subtitle: Text(l10n.theBrokersStoredState),
                  value: retainedOnly,
                  onChanged: (v) => setLocal(() => retainedOnly = v),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.save),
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
      name.text.trim().isEmpty ? l10n.snapshot2 : name.text.trim(),
      session.latestValues,
      filter: f,
      retainedOnly: retainedOnly,
    );
    await _store?.save(session.profile.id, b);
    if (!mounted) return;
    showSnack(context, l10n.savedTopicValueTopicValues(b.values.length));
    setState(() => _list = _load());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: BrokerPageTitle(l10n.snapshots, session: session)),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _store == null ? null : _take,
        icon: const Icon(Icons.add_a_photo_outlined),
        label: Text(l10n.takeSnapshot),
      ),
      body: FutureBuilder<List<BrokerSnapshot>>(
        future: _list,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final items = snap.data!;
          if (items.isEmpty) {
            return EmptyState(
              icon: Icons.compare_outlined,
              title: l10n.noSnapshotsYet,
              message: l10n.saveTheValueOfEveryTopic,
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
                    l10n.topicTopics(
                      Fmt.dateTime(b.created).substring(0, 16),
                      b.values.length,
                      b.filter,
                    ),
                    style: theme.textTheme.bodySmall,
                  ),
                  trailing: IconButton(
                    tooltip: l10n.delete,
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () async {
                      if (!await confirm(
                        context,
                        title: l10n.delete2(b.name),
                        confirmLabel: l10n.delete,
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
      appBar: AppBar(
        title: BrokerPageTitle(l10n.since(baseline.name), session: session),
      ),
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
                      l10n.changed2(diff.changed.length),
                      color: context.colors.warning,
                    ),
                    Tag(
                      l10n.newLabel(diff.added.length),
                      color: context.colors.success,
                    ),
                    Tag(
                      l10n.gone(diff.removed.length),
                      color: context.colors.danger,
                    ),
                    Tag(l10n.unchanged(diff.unchanged)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
                child: Text(
                  l10n.comparedWithTheLatestValueOf,
                  style: theme.textTheme.bodySmall,
                ),
              ),
              if (diff.isEmpty)
                SizedBox(
                  height: 260,
                  child: EmptyState(
                    icon: Icons.check_circle_outline,
                    title: l10n.nothingChanged,
                  ),
                ),
              if (diff.changed.isNotEmpty) SectionHeader(l10n.changed3),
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
              if (diff.added.isNotEmpty) SectionHeader(l10n.newLabel2),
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
              if (diff.removed.isNotEmpty) SectionHeader(l10n.gone2),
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
