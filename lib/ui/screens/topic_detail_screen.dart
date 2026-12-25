import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_tree.dart';
import '../../core/sparkplug.dart';
import '../../models/dashboard.dart';
import '../../models/mqtt_message.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/diff_view.dart';
import '../widgets/payload_view.dart';
import '../widgets/value_chart.dart';
import 'message_sheet.dart';
import 'alerts_screen.dart';
import 'compare_screen.dart';
import 'decoders_screen.dart';
import 'publish_tab.dart';
import 'tile_editor.dart';

/// Everything about one topic: latest value, history, chart and diff.
class TopicDetailScreen extends StatefulWidget {
  const TopicDetailScreen({
    super.key,
    required this.session,
    required this.topic,
    this.initialTab = 0,
    this.embedded = false,
  });

  final BrokerSession session;
  final String topic;
  final int initialTab;

  /// Shown inside a tablet pane (no back button).
  final bool embedded;

  @override
  State<TopicDetailScreen> createState() => _TopicDetailScreenState();
}

class _TopicDetailScreenState extends State<TopicDetailScreen> {
  /// Message ids picked in the history tab for comparison.
  final List<int> _compare = [];

  BrokerSession get session => widget.session;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final node = session.tree.find(widget.topic);
        final name =
            session.displayName(widget.topic) ?? widget.topic.split('/').last;
        final pinned = session.isPinned(widget.topic);
        return DefaultTabController(
          length: 4,
          initialIndex: widget.initialTab,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.embedded,
              title: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name.isEmpty ? '∅' : name,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    widget.topic,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.mono(
                      context,
                      size: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              actions: [
                IconButton(
                  tooltip: pinned
                      ? 'Remove from dashboard'
                      : 'Add to dashboard',
                  icon: Icon(pinned ? Icons.push_pin : Icons.push_pin_outlined),
                  onPressed: () => session.togglePin(widget.topic),
                ),
                IconButton(
                  tooltip: 'Publish to this topic',
                  icon: const Icon(Icons.send_outlined),
                  onPressed: () => showPublishSheet(
                    context,
                    session,
                    topic: widget.topic,
                    fromMessage: node?.last,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) => _menu(v, node),
                  itemBuilder: (_) => [
                    if (SparkplugTopic.edgeNodeOf(widget.topic) != null)
                      const PopupMenuItem(
                        value: 'rebirth',
                        child: Text('Request Sparkplug rebirth'),
                      ),
                    const PopupMenuItem(
                      value: 'rename',
                      child: Text('Friendly name…'),
                    ),
                    const PopupMenuItem(
                      value: 'copy',
                      child: Text('Copy topic'),
                    ),
                    const PopupMenuItem(
                      value: 'alert',
                      child: Text('Create alert…'),
                    ),
                    const PopupMenuItem(
                      value: 'tile',
                      child: Text('Add dashboard tile…'),
                    ),
                    const PopupMenuItem(
                      value: 'decoder',
                      child: Text('Create decoder…'),
                    ),
                    if (node != null && node.hasValue)
                      const PopupMenuItem(
                        value: 'export',
                        child: Text('Export history (CSV)'),
                      ),
                    if (node?.last?.retain ?? false)
                      const PopupMenuItem(
                        value: 'delete',
                        child: Text('Delete retained message'),
                      ),
                  ],
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Value'),
                  Tab(text: 'History'),
                  Tab(text: 'Chart'),
                  Tab(text: 'Diff'),
                ],
              ),
            ),
            body: node == null || !node.hasValue
                ? EmptyState(
                    icon: Icons.layers_clear_outlined,
                    title: 'No value',
                    message: node == null
                        ? 'This topic was removed (its retained message was cleared).'
                        : 'This topic only has sub-topics.',
                  )
                : Column(
                    children: [
                      if (session.checkFailures[widget.topic] case final f?)
                        Material(
                          color: AppTheme.danger.withValues(alpha: 0.12),
                          child: ListTile(
                            dense: true,
                            leading: const Icon(
                              Icons.rule,
                              color: AppTheme.danger,
                            ),
                            title: Text('Fails "${f.check.displayName}"'),
                            subtitle: Text(f.problems.join(' · ')),
                          ),
                        ),
                      Expanded(
                        child: TabBarView(
                          children: [
                            _ValueTab(session: session, node: node),
                            _historyTab(node),
                            _ChartTab(session: session, node: node),
                            _diffTab(node),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Future<void> _menu(String v, TopicNode? node) async {
    switch (v) {
      case 'alert':
        await showAlertRuleEditor(context, session, topic: widget.topic);
      case 'tile':
        await showTileEditor(context, session, topic: widget.topic);
      case 'decoder':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                DecoderEditorScreen(session: session, topic: widget.topic),
          ),
        );
      case 'rebirth':
        await requestRebirth(context, session, widget.topic);
      case 'rename':
        await renameTopic(context, session, widget.topic);
      case 'copy':
        await copyToClipboard(context, widget.topic, what: 'Topic copied');
      case 'export':
        await Exporter.share(
          node!.history,
          format: ExportFormat.csv,
          name: widget.topic,
        );
      case 'delete':
        if (!session.isConnected) {
          showSnack(context, 'Connect first', error: true);
          return;
        }
        final settings = context.read<AppSettings>();
        if (settings.confirmDestructive &&
            !await confirm(
              context,
              title: 'Delete retained message?',
              message:
                  'Publishes an empty retained message to ${widget.topic}.',
              confirmLabel: 'Delete',
              destructive: true,
            )) {
          return;
        }
        try {
          session.deleteRetained(widget.topic);
        } catch (e) {
          if (mounted) showSnack(context, '$e', error: true);
        }
    }
  }

  Widget _historyTab(TopicNode node) {
    final items = node.history.toList().reversed.toList();
    final theme = Theme.of(context);
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          color: theme.colorScheme.surfaceContainerHighest.withValues(
            alpha: 0.3,
          ),
          child: Text(
            _compare.isEmpty
                ? '${node.messageCount} messages received · keeping last '
                      '${node.history.length}. Long-press two to compare.'
                : _compare.length == 1
                ? 'Select one more message to compare'
                : 'Comparing 2 messages — see the Diff tab',
            style: theme.textTheme.bodySmall,
          ),
        ),
        Expanded(
          child: ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final m = items[i];
              final prev = i + 1 < items.length ? items[i + 1] : null;
              final selected = _compare.contains(m.id);
              final changed = prev != null && !_samePayload(prev, m);
              return ListTile(
                selected: selected,
                selectedTileColor: theme.colorScheme.primaryContainer
                    .withValues(alpha: 0.4),
                dense: true,
                leading: Container(
                  width: 4,
                  height: 32,
                  decoration: BoxDecoration(
                    color: changed
                        ? AppTheme.warning
                        : theme.colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                title: Text(
                  m.decoded.isEmpty
                      ? '(empty)'
                      : PayloadCodec.preview(m.decoded, m.payload),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(context, size: 12.5),
                ),
                subtitle: Row(
                  children: [
                    Text(Fmt.time(m.timestamp)),
                    const SizedBox(width: 8),
                    Text(PayloadCodec.formatBytes(m.size)),
                    if (prev != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        '+${Fmt.duration(m.timestamp.difference(prev.timestamp))}',
                      ),
                    ],
                  ],
                ),
                trailing: Wrap(
                  spacing: 4,
                  children: [if (m.retain) const RetainTag(), QosTag(m.qos)],
                ),
                onTap: _compare.isNotEmpty
                    ? () => _toggleCompare(m, context)
                    : () => showMessageSheet(
                        context,
                        session,
                        m,
                        showOpenTopic: false,
                      ),
                onLongPress: () => _toggleCompare(m, context),
              );
            },
          ),
        ),
      ],
    );
  }

  /// [tabContext] must be below the DefaultTabController (a list item's).
  void _toggleCompare(MqttMessageRecord m, BuildContext tabContext) {
    setState(() {
      if (!_compare.remove(m.id)) {
        if (_compare.length == 2) _compare.removeAt(0);
        _compare.add(m.id);
      }
    });
    if (_compare.length == 2) {
      DefaultTabController.maybeOf(tabContext)?.animateTo(3);
    }
  }

  static bool _samePayload(MqttMessageRecord a, MqttMessageRecord b) {
    if (a.payload.length != b.payload.length) return false;
    for (var i = 0; i < a.payload.length; i++) {
      if (a.payload[i] != b.payload[i]) return false;
    }
    return true;
  }

  Widget _diffTab(TopicNode node) {
    MqttMessageRecord? before, after;
    if (_compare.length == 2) {
      final picked = node.history
          .where((m) => _compare.contains(m.id))
          .toList();
      if (picked.length == 2) {
        before = picked[0];
        after = picked[1];
      }
    }
    before ??= node.previous;
    after ??= node.last;
    if (before == null || after == null) {
      return const EmptyState(
        icon: Icons.difference_outlined,
        title: 'Nothing to compare yet',
        message:
            'The diff appears once this topic has received at least '
            'two messages.',
      );
    }
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Text(Fmt.time(before.timestamp), style: theme.textTheme.titleSmall),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6),
              child: Icon(Icons.arrow_forward, size: 16),
            ),
            Text(Fmt.time(after.timestamp), style: theme.textTheme.titleSmall),
            const Spacer(),
            if (_compare.length == 2)
              TextButton(
                onPressed: () => setState(_compare.clear),
                child: const Text('Latest two'),
              ),
          ],
        ),
        const SizedBox(height: 8),
        DiffView(before: before, after: after),
      ],
    );
  }
}

class _ValueTab extends StatelessWidget {
  const _ValueTab({required this.session, required this.node});
  final BrokerSession session;
  final TopicNode node;

  @override
  Widget build(BuildContext context) {
    final m = node.last!;
    final theme = Theme.of(context);
    final now = DateTime.now();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _Breadcrumbs(topic: node.path),
        const SizedBox(height: 12),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${Fmt.dateTime(m.timestamp)} · ${Fmt.ago(m.timestamp, now)}',
              style: theme.textTheme.bodySmall,
            ),
            QosTag(m.qos),
            if (m.retain) const RetainTag(),
            Tag(PayloadCodec.formatBytes(m.size)),
            Tag(m.decoded.decoder ?? m.decoded.kind.name.toUpperCase()),
            Tag('${node.messageCount} msgs'),
            if (m.restored)
              const Tag(
                'last session',
                icon: Icons.history,
                tooltip: 'Saved when the app last ran; not received live yet',
              ),
          ],
        ),
        const SizedBox(height: 16),
        PayloadView(message: m),
        const SizedBox(height: 20),
        const SectionHeader('Message', padding: EdgeInsets.only(bottom: 6)),
        MessageMetaTable(message: m),
        if (node.messageCount > 1) ...[
          const SizedBox(height: 16),
          const SectionHeader('Timing', padding: EdgeInsets.only(bottom: 6)),
          _TimingTable(node: node),
        ],
      ],
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.topic});
  final String topic;

  @override
  Widget build(BuildContext context) {
    final parts = topic.split('/');
    final theme = Theme.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        for (var i = 0; i < parts.length; i++) ...[
          if (i > 0)
            Icon(
              Icons.chevron_right,
              size: 16,
              color: theme.colorScheme.outline,
            ),
          Text(
            parts[i].isEmpty ? '∅' : parts[i],
            style: AppTheme.mono(
              context,
              size: 13,
              color: i == parts.length - 1
                  ? theme.colorScheme.primary
                  : theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _TimingTable extends StatelessWidget {
  const _TimingTable({required this.node});
  final TopicNode node;

  @override
  Widget build(BuildContext context) {
    final h = node.history.toList();
    final gaps = <int>[
      for (var i = 1; i < h.length; i++)
        h[i].timestamp.difference(h[i - 1].timestamp).inMilliseconds,
    ];
    if (gaps.isEmpty) return const SizedBox.shrink();
    final avg = gaps.reduce((a, b) => a + b) / gaps.length;
    final theme = Theme.of(context);
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          SizedBox(
            width: 128,
            child: Text(
              k,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Text(v, style: theme.textTheme.bodySmall),
        ],
      ),
    );
    String ms(num v) => v < 1000
        ? '${v.round()} ms'
        : Fmt.duration(Duration(milliseconds: v.round()));
    return Column(
      children: [
        row('Avg interval', ms(avg)),
        row('Min interval', ms(gaps.reduce(min))),
        row('Max interval', ms(gaps.reduce(max))),
        row('Rate', '${(1000 / max(avg, 1)).toStringAsFixed(2)} msg/s'),
      ],
    );
  }
}

class _ChartTab extends StatefulWidget {
  const _ChartTab({required this.session, required this.node});
  final BrokerSession session;
  final TopicNode node;

  @override
  State<_ChartTab> createState() => _ChartTabState();
}

class _ChartTabState extends State<_ChartTab> {
  String? _field;
  bool _stepped = false;

  @override
  Widget build(BuildContext context) {
    final history = widget.node.history.toList();
    final fieldsPer = [
      for (final m in history) PayloadCodec.numericFields(m.decoded),
    ];
    final keys = <String>{for (final f in fieldsPer) ...f.keys}.toList();
    if (keys.isEmpty) {
      return const EmptyState(
        icon: Icons.show_chart,
        title: 'No numeric data',
        message:
            'Charts are available for numbers, booleans and numeric '
            'fields inside JSON payloads.',
      );
    }
    // Prefer Sparkplug metrics over bookkeeping fields such as `seq`.
    final field = keys.contains(_field)
        ? _field!
        : keys.firstWhere(
            (k) => k.startsWith('metrics.'),
            orElse: () => keys.first,
          );
    final points = <ChartPoint>[
      for (var i = 0; i < history.length; i++)
        if (fieldsPer[i].containsKey(field))
          ChartPoint(history[i].timestamp, fieldsPer[i][field]!),
    ];
    final values = points.map((p) => p.value).toList();
    final theme = Theme.of(context);

    Widget stat(String label, double v) => Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            Fmt.number(v),
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (keys.length > 1 || keys.first.isNotEmpty)
          DropdownButtonFormField<String>(
            initialValue: field,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Field'),
            items: [
              for (final k in keys)
                DropdownMenuItem(
                  value: k,
                  child: Text(
                    k.isEmpty ? '(value)' : k,
                    style: AppTheme.mono(context, size: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: (v) => setState(() => _field = v),
          ),
        const SizedBox(height: 16),
        Row(
          children: [
            stat('Last', values.last),
            stat('Min', values.reduce(min)),
            stat('Max', values.reduce(max)),
            stat('Avg', values.reduce((a, b) => a + b) / values.length),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          height: 260,
          child: points.length < 2
              ? const Center(child: Text('Waiting for more data points…'))
              : ValueChart(points: points, stepped: _stepped),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Text('${points.length} points', style: theme.textTheme.bodySmall),
            TextButton.icon(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CompareScreen(
                    session: widget.session,
                    initial: [SeriesRef(topic: widget.node.path, field: field)],
                  ),
                ),
              ),
              icon: const Icon(Icons.stacked_line_chart, size: 18),
              label: const Text('Compare'),
            ),
            const Spacer(),
            const Text('Stepped'),
            Switch(
              value: _stepped,
              onChanged: (v) => setState(() => _stepped = v),
            ),
          ],
        ),
      ],
    );
  }
}
