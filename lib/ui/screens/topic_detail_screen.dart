import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/chart_fields.dart';
import '../../core/formatters.dart';
import '../../core/json_changes.dart';
import '../../core/payload_codec.dart';
import '../../core/quiet_topics.dart';
import '../../core/topic_tree.dart';
import '../../l10n/l10n.dart';
import '../../core/sparkplug.dart';
import '../../models/dashboard.dart';
import '../../models/mqtt_message.dart';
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
import 'export_screen.dart';
import 'publish_tab.dart';
import 'session_screen.dart';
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

  /// The history as it was when paused, or null while live.
  List<MqttMessageRecord>? _frozen;
  bool _heldByScroll = false;
  final _historyScroll = ScrollController();

  @override
  void dispose() {
    _historyScroll.dispose();
    super.dispose();
  }

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    // Opened from a paused workspace: show the same moment.
    final at = session.view.pausedAt;
    final node = session.tree.find(widget.topic);
    if (at != null && node != null) {
      final then = [
        for (final m in node.history)
          if (!m.timestamp.isAfter(at)) m,
      ];
      if (then.isNotEmpty) _frozen = then;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final node = session.tree.find(widget.topic);
        final history = _frozen ?? node?.history.toList() ?? const [];
        final name =
            session.displayName(widget.topic) ?? widget.topic.split('/').last;
        final theme = Theme.of(context);
        final canPublish = !session.isReplay && !session.profile.readOnly;
        return DefaultTabController(
          length: 4,
          initialIndex: widget.initialTab,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.embedded,
              titleSpacing: widget.embedded ? 16 : 0,
              title: Text(
                name.isEmpty ? '∅' : name,
                overflow: TextOverflow.ellipsis,
              ),
              actions: [
                if (!session.isReplay && history.isNotEmpty)
                  IconButton(
                    tooltip: _frozen == null
                        ? context.l10n.pauseView
                        : context.l10n.resumeView,
                    icon: Icon(
                      _frozen == null ? Icons.pause : Icons.play_arrow,
                    ),
                    onPressed: () => _frozen == null
                        ? setState(() => _frozen = history)
                        : _resume(),
                  ),
                if (canPublish)
                  IconButton(
                    tooltip: 'Publish to this topic',
                    icon: const Icon(Icons.send_outlined),
                    onPressed: () => showPublishSheet(
                      context,
                      session,
                      topic: widget.topic,
                      fromMessage: history.lastOrNull,
                      keepDraft: true,
                    ),
                  ),
                _menuButton(context, node, canPublish),
              ],
              bottom: TabBar(
                // With large fonts or on the smallest phones the names don't fit
                // side by side.
                isScrollable:
                    MediaQuery.textScalerOf(context).scale(10) > 13 ||
                    MediaQuery.sizeOf(context).width < 350,
                tabs: const [
                  Tab(text: 'Value'),
                  Tab(text: 'History'),
                  Tab(text: 'Chart'),
                  Tab(text: 'Diff'),
                ],
              ),
            ),
            body: Column(
              children: [
                if (!session.isConnected &&
                    !session.isReplay &&
                    !widget.embedded)
                  StatusStrip(
                    icon: Icons.cloud_off,
                    color: context.colors.warning,
                    text:
                        'Not connected${session.offlineSince == null ? '' : ' since ${Fmt.time(session.offlineSince!, millis: false)}'}. '
                        'No new messages can arrive.',
                  ),
                if (_frozen != null)
                  StatusStrip(
                    icon: Icons.pause,
                    color: theme.colorScheme.primary,
                    text:
                        'Paused at ${Fmt.time(_frozen!.last.timestamp, millis: false)}'
                        '${_newer(node) == 0 ? '' : ', ${_newer(node)} newer'}',
                    action: TextButton(
                      onPressed: _resume,
                      child: const Text('Resume'),
                    ),
                  ),
                if (session.checkFailures[widget.topic] case final f?)
                  StatusStrip(
                    icon: Icons.rule,
                    color: context.colors.danger,
                    text:
                        'Fails "${f.check.displayName}": '
                        '${f.problems.join(' · ')}',
                  ),
                Expanded(
                  child: node == null || history.isEmpty
                      ? EmptyState(
                          icon: Icons.layers_clear_outlined,
                          title: 'No value',
                          message: node == null
                              ? session.wasDeleted(widget.topic)
                                    ? 'The retained message was deleted from '
                                          'the broker.'
                                    : 'The data was cleared in this app. The '
                                          'topic shows again when a message '
                                          'arrives.'
                              : 'Nothing was received on this topic itself, '
                                    'only below it.',
                        )
                      : TabBarView(
                          children: [
                            _ValueTab(
                              session: session,
                              node: node,
                              history: history,
                            ),
                            _historyTab(node, history),
                            _ChartTab(
                              session: session,
                              topic: widget.topic,
                              history: history,
                            ),
                            _diffTab(history),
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

  void _resume() {
    setState(() {
      _frozen = null;
      _heldByScroll = false;
      _compare.clear();
    });
    if (_historyScroll.hasClients) _historyScroll.jumpTo(0);
  }

  /// New messages must not move the rows someone is reading: the list holds
  /// still while it is scrolled and goes on when it is back at the top.
  bool _onHistoryScroll(ScrollNotification n) {
    if (n is! ScrollUpdateNotification || session.isReplay) return false;
    if (n.metrics.pixels > 8 && _frozen == null) {
      setState(() {
        _heldByScroll = true;
        _frozen = session.tree.find(widget.topic)?.history.toList();
      });
    } else if (n.metrics.pixels <= 0 && _heldByScroll && _compare.isEmpty) {
      setState(() {
        _heldByScroll = false;
        _frozen = null;
      });
    }
    return false;
  }

  int _newer(TopicNode? node) {
    if (node == null || _frozen == null) return 0;
    final last = _frozen!.last.id;
    var n = 0;
    for (var i = node.history.length - 1; i >= 0; i--) {
      if (node.history.elementAt(i).id <= last) break;
      n++;
    }
    return n;
  }

  Widget _menuButton(BuildContext context, TopicNode? node, bool canPublish) {
    final pinned = session.isPinned(widget.topic);
    PopupMenuItem<VoidCallback> item(String label, VoidCallback run) =>
        PopupMenuItem(value: run, child: Text(label));
    return PopupMenuButton<VoidCallback>(
      onSelected: (f) => f(),
      itemBuilder: (_) => [
        item(
          'Copy topic',
          () => copyToClipboard(context, widget.topic, what: 'Topic copied'),
        ),
        item('Show in Stream', () {
          session.view.showInStream(widget.topic, WorkspaceTab.stream);
          if (!widget.embedded) returnToWorkspace(context, session);
        }),
        item('Show in Topics', () {
          session.view.showInTree(widget.topic, WorkspaceTab.topics);
          if (!widget.embedded) returnToWorkspace(context, session);
        }),
        const PopupMenuDivider(),
        item(
          pinned ? 'Remove from dashboard' : 'Add to dashboard',
          () => togglePinWithUndo(context, session, widget.topic),
        ),
        item(
          'Design a dashboard tile…',
          () => showTileEditor(context, session, topic: widget.topic),
        ),
        item(
          'Create alert…',
          () => showAlertRuleEditor(context, session, topic: widget.topic),
        ),
        item(
          'Create decoder…',
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DecoderEditorScreen(session: session, topic: widget.topic),
            ),
          ),
        ),
        item(
          'Friendly name…',
          () => renameTopic(context, session, widget.topic),
        ),
        if (node != null && node.hasValue)
          item(
            'Export history…',
            () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => ExportScreen(
                  source: ExportSource.messages(
                    node.history,
                    name: widget.topic,
                    nameIsTopic: true,
                  ),
                  formats: const [ExportFormat.csv, ExportFormat.json],
                ),
              ),
            ),
          ),
        if (canPublish) ...[
          if (SparkplugTopic.edgeNodeOf(widget.topic) != null)
            item(
              'Request Sparkplug rebirth',
              () => requestRebirth(context, session, widget.topic),
            ),
          if (node != null && node.hasValue) ...[
            const PopupMenuDivider(),
            item(
              'Delete retained message',
              () => deleteRetainedWithConfirm(context, session, node),
            ),
          ],
        ],
      ],
    );
  }

  Widget _historyTab(TopicNode node, List<MqttMessageRecord> history) {
    final theme = Theme.of(context);
    final gone = node.messageCount - node.history.length;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: Row(
            children: [
              Expanded(
                child: Text(switch (_compare.length) {
                  0 => 'Hold two messages to compare them.',
                  1 => 'Now pick the second one.',
                  _ => 'Two picked. The Diff tab compares them.',
                }, style: muted),
              ),
              if (_compare.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_compare.clear),
                  child: const Text('Clear'),
                ),
            ],
          ),
        ),
        const Divider(),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onHistoryScroll,
            child: ListView.builder(
              controller: _historyScroll,
              findChildIndexCallback: (key) {
                final i = history.indexWhere(
                  (m) => m.id == (key as ValueKey<int>).value,
                );
                return i < 0 ? null : history.length - 1 - i;
              },
              itemCount: history.length + 1,
              itemBuilder: (context, i) {
                if (i == history.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      gone > 0
                          ? '${Fmt.compact(gone)} older messages are no longer '
                                'in memory. Settings has the limit per topic.'
                          : 'That is everything received since connecting.',
                      style: muted,
                    ),
                  );
                }
                final n = history.length - 1 - i;
                return _historyRow(
                  context,
                  history[n],
                  n > 0 ? history[n - 1] : null,
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _historyRow(
    BuildContext context,
    MqttMessageRecord m,
    MqttMessageRecord? prev,
  ) {
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final selected = _compare.contains(m.id);
    final change = prev == null ? null : describeChange(prev, m);
    return InkWell(
      // Follows its message, so a press that began on it stays on it.
      key: ValueKey(m.id),
      onTap: _compare.isNotEmpty
          ? () => _toggleCompare(m, context)
          : () => showMessageSheet(context, session, m, showOpenTopic: false),
      onLongPress: () => _toggleCompare(m, context),
      child: Container(
        color: selected ? theme.colorScheme.primaryContainer : null,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (m.outgoing) ...[
                  Icon(
                    Icons.north_east,
                    size: 14,
                    color: context.colors.outgoing,
                    semanticLabel: 'Published here',
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    '${m.restored ? Fmt.dateTime(m.timestamp) : Fmt.time(m.timestamp)}'
                    '${prev == null ? '' : '  +${Fmt.interval(m.timestamp.difference(prev.timestamp))}'}',
                    style: muted,
                  ),
                ),
                if (m.restored) ...[
                  Icon(
                    Icons.history,
                    size: 14,
                    color: theme.colorScheme.onSurfaceVariant,
                    semanticLabel: 'From an earlier session',
                  ),
                  const SizedBox(width: 6),
                ],
                if (m.retain) ...[const RetainTag(), const SizedBox(width: 6)],
                Text(
                  'QoS ${m.qos} · ${PayloadCodec.formatBytes(m.size)}',
                  style: muted,
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              m.decoded.isEmpty
                  ? '(empty)'
                  : PayloadCodec.preview(m.decoded, m.payload),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(context, size: 13),
            ),
            if (change != null)
              Text(
                change,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: change == noChange
                      ? theme.colorScheme.onSurfaceVariant
                      : context.colors.warning,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// [tabContext] must be below the DefaultTabController (a list item's).
  void _toggleCompare(MqttMessageRecord m, BuildContext tabContext) {
    setState(() {
      if (!session.isReplay) {
        _frozen ??= session.tree.find(widget.topic)?.history.toList();
      }
      if (!_compare.remove(m.id)) {
        if (_compare.length == 2) _compare.removeAt(0);
        _compare.add(m.id);
      }
    });
    if (_compare.length == 2) {
      DefaultTabController.maybeOf(tabContext)?.animateTo(3);
    }
  }

  Widget _diffTab(List<MqttMessageRecord> history) {
    MqttMessageRecord? before, after;
    if (_compare.length == 2) {
      final picked = history.where((m) => _compare.contains(m.id)).toList();
      if (picked.length == 2) {
        before = picked[0];
        after = picked[1];
      }
    }
    if (history.length >= 2) {
      before ??= history[history.length - 2];
      after ??= history.last;
    }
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
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              '${Fmt.time(before.timestamp)} to ${Fmt.time(after.timestamp)}, '
              '${Fmt.interval(after.timestamp.difference(before.timestamp))} '
              'apart',
              style: theme.textTheme.bodyMedium,
            ),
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

const noChange = 'Same as before';

/// What differs between two payloads, in one line.
String describeChange(MqttMessageRecord a, MqttMessageRecord b) {
  if (_samePayload(a, b)) return noChange;
  final x = a.decoded.json, y = b.decoded.json;
  if (x is Map && y is Map || x is List && y is List) {
    final changes = JsonChanges.between(x, y);
    // Same content, other formatting or key order.
    if (changes.isEmpty) return noChange;
    String part(JsonChange c) {
      String v(Object? o) {
        final s = o is Map || o is List ? '…' : '$o';
        return s.length > 24 ? '${s.substring(0, 24)}…' : s;
      }

      if (c.removed) return '${c.path} removed';
      return c.before == null
          ? '${c.path} ${v(c.after)}'
          : '${c.path} was ${v(c.before)}, now ${v(c.after)}';
    }

    final more = changes.length - 3;
    return '${changes.take(3).map(part).join(', ')}'
        '${more > 0 ? ', $more more' : ''}';
  }
  final n = double.tryParse(a.decoded.text ?? '');
  final m = double.tryParse(b.decoded.text ?? '');
  if (n != null && m != null && n.isFinite && m.isFinite) {
    final d = m - n;
    return '${d > 0 ? '+' : ''}${Fmt.number(d)}';
  }
  return 'Changed';
}

bool _samePayload(MqttMessageRecord a, MqttMessageRecord b) {
  if (a.payload.length != b.payload.length) return false;
  for (var i = 0; i < a.payload.length; i++) {
    if (a.payload[i] != b.payload[i]) return false;
  }
  return true;
}

class _ValueTab extends StatelessWidget {
  const _ValueTab({
    required this.session,
    required this.node,
    required this.history,
  });
  final BrokerSession session;
  final TopicNode node;
  final List<MqttMessageRecord> history;

  @override
  Widget build(BuildContext context) {
    final m = history.last;
    final prev = history.length > 1 ? history[history.length - 2] : null;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final structured = m.decoded.json is Map || m.decoded.json is List;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        SelectableText(node.path, style: AppTheme.mono(context, size: 13)),
        const SizedBox(height: 10),
        _Freshness(session: session, node: node, message: m),
        const SizedBox(height: 8),
        PayloadView(
          message: m,
          previous: prev,
          fieldActions: [
            (
              icon: Icons.show_chart,
              label: 'Chart this field',
              numeric: true,
              run: (path) => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => CompareScreen(
                    session: session,
                    initial: [SeriesRef(topic: node.path, field: path)],
                  ),
                ),
              ),
            ),
            (
              icon: Icons.dashboard_customize_outlined,
              label: 'Add to dashboard',
              numeric: false,
              run: (path) {
                session.saveTile(
                  DashboardTile(
                    type: TileType.value,
                    title: path.split('.').last,
                    topic: node.path,
                    field: path,
                  ),
                );
                showSnack(context, 'Added to dashboard');
              },
            ),
            (
              icon: Icons.notifications_none,
              label: 'Create alert…',
              numeric: false,
              run: (path) => showAlertRuleEditor(
                context,
                session,
                topic: node.path,
                field: path,
              ),
            ),
          ],
        ),
        if (prev != null && !structured)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(switch (describeChange(prev, m)) {
              noChange => 'Same as the message before.',
              final c =>
                'Before: ${prev.decoded.isEmpty ? '(empty)' : PayloadCodec.preview(prev.decoded, prev.payload, maxLength: 80)}'
                    '${c == 'Changed' ? '' : ' ($c)'}',
            }, style: muted),
          ),
        const SizedBox(height: 20),
        const SectionHeader('Message', padding: EdgeInsets.only(bottom: 6)),
        MessageMetaTable(message: m),
        FactRow('Received', Fmt.dateTime(m.timestamp)),
        const SizedBox(height: 16),
        const SectionHeader('Timing', padding: EdgeInsets.only(bottom: 6)),
        _TimingTable(node: node, history: history),
      ],
    );
  }
}

/// How current the value is, in words, updated every second.
class _Freshness extends StatefulWidget {
  const _Freshness({
    required this.session,
    required this.node,
    required this.message,
  });
  final BrokerSession session;
  final TopicNode node;
  final MqttMessageRecord message;

  @override
  State<_Freshness> createState() => _FreshnessState();
}

class _FreshnessState extends State<_Freshness> {
  late final Timer _timer = Timer.periodic(const Duration(seconds: 1), (_) {
    if (mounted) setState(() {});
  });

  @override
  void initState() {
    super.initState();
    _timer;
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = widget.message;
    final age = DateTime.now().difference(m.timestamp);
    final ago = age.inSeconds < 1
        ? 'just now'
        : '${Fmt.shortDuration(age)} ago';
    final usual = m.restored || m.retain
        ? null
        : QuietTopics.usualInterval(widget.node, recent: 20);
    final late =
        usual != null &&
        QuietTopic(
          widget.node,
          age,
          usual,
          observed: widget.session.observedSilence(
            widget.node.path,
            m.timestamp,
          ),
        ).isOverdue;
    final (icon, text, color) = m.restored
        ? (
            Icons.history,
            'Saved from an earlier session, $ago. Nothing received since.',
            theme.colorScheme.onSurfaceVariant,
          )
        : m.outgoing
        ? (
            Icons.north_east,
            'Published from this app $ago',
            context.colors.outgoing,
          )
        : m.retain
        ? (
            Icons.inventory_2_outlined,
            'Stored by the broker, delivered $ago. When it was published is '
                'not known.',
            theme.colorScheme.onSurfaceVariant,
          )
        : late
        ? (
            Icons.timer_off_outlined,
            'Received $ago. Messages usually come every '
                '${Fmt.interval(usual)}, so this one is late.',
            context.colors.warning,
          )
        : (
            Icons.sensors,
            'Received $ago'
                '${usual == null ? '' : ', usually every ${Fmt.interval(usual)}'}',
            theme.colorScheme.onSurfaceVariant,
          );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 1),
          child: Icon(icon, size: 16, color: color),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

class _TimingTable extends StatelessWidget {
  const _TimingTable({required this.node, required this.history});
  final TopicNode node;
  final List<MqttMessageRecord> history;

  @override
  Widget build(BuildContext context) {
    final live = [
      for (final m in history)
        if (!m.restored && !m.retain) m,
    ];
    final gaps = <int>[
      for (var i = 1; i < live.length; i++)
        live[i].timestamp.difference(live[i - 1].timestamp).inMilliseconds,
    ]..sort();
    String ms(num v) => Fmt.interval(Duration(milliseconds: v.round()));
    return Column(
      children: [
        FactRow('Messages', '${node.messageCount}'),
        if (gaps.isNotEmpty) ...[
          FactRow('Usual interval', ms(gaps[gaps.length ~/ 2])),
          FactRow('Shortest', ms(gaps.first)),
          FactRow('Longest', ms(gaps.last)),
          FactRow('Based on', 'the last ${live.length} live messages'),
        ],
      ],
    );
  }
}

class _ChartTab extends StatefulWidget {
  const _ChartTab({
    required this.session,
    required this.topic,
    required this.history,
  });
  final BrokerSession session;
  final String topic;
  final List<MqttMessageRecord> history;

  @override
  State<_ChartTab> createState() => _ChartTabState();
}

class _ChartTabState extends State<_ChartTab> {
  /// Chosen once, so the chart doesn't jump between fields on its own.
  String? _field;
  bool _stepped = false;

  @override
  Widget build(BuildContext context) {
    final history = widget.history;
    final fieldsPer = [
      for (final m in history) PayloadCodec.numericFields(m.decoded),
    ];
    final keys = <String>{for (final f in fieldsPer) ...f.keys}.toList();
    if (keys.isEmpty) {
      return const EmptyState(
        icon: Icons.show_chart,
        title: 'Nothing to chart',
        message:
            'Numbers, on/off values and numeric fields inside JSON can be '
            'charted. This topic has none.',
      );
    }
    if (!keys.contains(_field)) _field = ChartFields.pick(fieldsPer);
    final field = _field!;
    final points = <ChartPoint>[
      for (var i = 0; i < history.length; i++)
        if (fieldsPer[i][field] case final v?)
          ChartPoint(history[i].timestamp, v),
    ];
    final values = points.map((p) => p.value).toList();
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    Widget stat(String label, double v) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: muted),
        Text(Fmt.number(v), style: theme.textTheme.titleMedium),
      ],
    );
    final gaps = !_stepped && MultiChart.withGaps(points).contains(null);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (keys.length > 1 || keys.first.isNotEmpty) ...[
          DropdownButtonFormField<String>(
            key: ValueKey(field),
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
        ],
        Wrap(
          spacing: 28,
          runSpacing: 8,
          children: [
            stat('Latest', values.last),
            stat('Lowest', values.reduce(min)),
            stat('Highest', values.reduce(max)),
            stat('Average', values.reduce((a, b) => a + b) / values.length),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 260,
          child: points.length < 2
              ? const Center(child: Text('One value so far.'))
              : ValueChart(points: points, stepped: _stepped),
        ),
        const SizedBox(height: 8),
        Text(
          '${points.length} values'
          '${gaps ? '. The line breaks where nothing arrived for a while.' : ''}',
          style: muted,
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Hold each value until the next'),
          subtitle: const Text('For topics that only send changes'),
          value: _stepped,
          onChanged: (v) => setState(() => _stepped = v),
        ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => CompareScreen(
                  session: widget.session,
                  initial: [SeriesRef(topic: widget.topic, field: field)],
                ),
              ),
            ),
            icon: const Icon(Icons.stacked_line_chart, size: 18),
            label: const Text('Compare with other topics'),
          ),
        ),
      ],
    );
  }
}
