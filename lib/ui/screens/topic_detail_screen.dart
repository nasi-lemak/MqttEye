import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/chart_fields.dart';
import '../../core/formatters.dart';
import '../../core/json_changes.dart';
import '../../core/json_path.dart';
import '../../core/payload_codec.dart';
import '../../core/quiet_topics.dart';
import '../../core/topic_tree.dart';
import '../../core/trouble.dart';
import '../../l10n/l10n.dart';
import '../../core/sparkplug.dart';
import '../../models/dashboard.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/payload_line.dart';
import '../widgets/publish_safety.dart';
import '../widgets/diff_view.dart';
import '../widgets/trouble_view.dart';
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
        final pausedAt = widget.embedded ? session.view.pausedAt : null;
        final history =
            _frozen ??
            [
              if (node != null)
                for (final m in node.history)
                  // Beside a paused tree, the same moment.
                  if (pausedAt == null || !m.timestamp.isAfter(pausedAt)) m,
            ];
        final name =
            session.displayName(widget.topic) ?? _lastLevels(widget.topic);
        final theme = Theme.of(context);
        final canPublish = !session.isReplay && !session.readOnly;
        return DefaultTabController(
          length: 4,
          initialIndex: widget.initialTab,
          child: Scaffold(
            appBar: AppBar(
              automaticallyImplyLeading: !widget.embedded,
              titleSpacing: widget.embedded ? 16 : 0,
              title: widget.embedded
                  ? Text(
                      name.isEmpty ? '∅' : name,
                      overflow: TextOverflow.ellipsis,
                    )
                  : BrokerPageTitle(
                      name.isEmpty ? '∅' : name,
                      session: session,
                    ),
              actions: [
                // In a pane, the workspace has the button for both.
                if (!session.isReplay && history.isNotEmpty && !widget.embedded)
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
                    tooltip: l10n.publishToThisTopic,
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
                tabs: [
                  Tab(text: l10n.value),
                  Tab(text: l10n.history2),
                  Tab(text: l10n.chart),
                  Tab(text: l10n.diff),
                ],
              ),
            ),
            body: Column(
              children: [
                // Which one it is, also on a screenshot of the chart.
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 2),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: InkWell(
                      onLongPress: () => copyToClipboard(
                        context,
                        widget.topic,
                        what: l10n.topicCopied,
                      ),
                      child: Text(
                        widget.topic,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.mono(
                          context,
                          size: 13,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                ),
                if (!session.isConnected &&
                    !session.isReplay &&
                    !widget.embedded)
                  StatusStrip(
                    icon: Icons.cloud_off,
                    color: context.colors.warning,
                    text: l10n.notSelectSinceNoNewMessages(
                      session.offlineSince == null
                          ? 'none'
                          : Fmt.time(session.offlineSince!, millis: false),
                    ),
                  ),
                if (!widget.embedded) UnlockedBar(session: session),
                if (_frozen != null)
                  StatusStrip(
                    icon: Icons.pause,
                    color: theme.colorScheme.primary,
                    text: l10n.pausedAtNewer(
                      Fmt.time(_frozen!.last.timestamp, millis: false),
                      _newer(node),
                    ),
                    action: TextButton(
                      onPressed: _resume,
                      child: Text(l10n.resume),
                    ),
                  ),
                if (node?.trouble case final t?
                    when t.kind == TroubleKind.brokenJson)
                  StatusStrip(
                    icon: Icons.error_outline,
                    color: context.colors.danger,
                    text: describeTrouble(t),
                  ),
                if (session.checkFailures[widget.topic] case final f?)
                  StatusStrip(
                    icon: Icons.rule,
                    color: context.colors.danger,
                    text: l10n.fails(
                      f.check.displayName,
                      f.problems.join(' · '),
                    ),
                  ),
                Expanded(
                  child: node == null || history.isEmpty
                      ? EmptyState(
                          icon: Icons.layers_clear_outlined,
                          title: l10n.noValue,
                          message: node == null
                              ? session.wasDeleted(widget.topic)
                                    ? l10n.theRetainedMessageWasDeletedFrom
                                    : l10n.theDataWasClearedInThis
                              : l10n.nothingWasReceivedOnThisTopic,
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
          l10n.copyTopic,
          () => copyToClipboard(context, widget.topic, what: l10n.topicCopied),
        ),
        item(l10n.showInStream, () {
          session.view.showInStream(widget.topic, WorkspaceTab.stream);
          if (!widget.embedded) returnToWorkspace(context, session);
        }),
        item(l10n.showInTopics, () {
          session.view.showInTree(widget.topic, WorkspaceTab.topics);
          if (!widget.embedded) returnToWorkspace(context, session);
        }),
        const PopupMenuDivider(),
        item(
          pinned ? l10n.removeFromDashboard : l10n.addToDashboard,
          () => togglePinWithUndo(context, session, widget.topic),
        ),
        item(
          l10n.designADashboardTile,
          () => showTileEditor(context, session, topic: widget.topic),
        ),
        item(
          l10n.createAlert,
          () => showAlertRuleEditor(context, session, topic: widget.topic),
        ),
        item(
          l10n.createDecoder,
          () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) =>
                  DecoderEditorScreen(session: session, topic: widget.topic),
            ),
          ),
        ),
        item(
          l10n.friendlyName,
          () => renameTopic(context, session, widget.topic),
        ),
        if (node != null && node.hasValue)
          item(
            l10n.exportHistory,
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
              l10n.requestSparkplugRebirth,
              () => requestRebirth(context, session, widget.topic),
            ),
          if (node != null && node.hasValue) ...[
            const PopupMenuDivider(),
            item(
              l10n.deleteRetainedMessage,
              () => deleteRetainedWithConfirm(context, session, node),
            ),
          ],
        ],
      ],
    );
  }

  /// Many topics end in "state" or "value": the level before says of what.
  static String _lastLevels(String topic) {
    final levels = topic.split('/');
    // The whole topic stands below: no need to say the same twice.
    return levels.length < 3
        ? levels.last
        : levels.sublist(levels.length - 2).join('/');
  }

  /// Which messages the history shows: null all, '' every change, otherwise
  /// changes of this field.
  String? _changesOf;

  /// For messages by id: whether they differ from the one before.
  final _differs = <int, bool>{};

  /// Each message to show, with the one it is compared to.
  List<(MqttMessageRecord, MqttMessageRecord?)> _shown(
    List<MqttMessageRecord> history,
  ) {
    final field = _changesOf;
    final out = <(MqttMessageRecord, MqttMessageRecord?)>[];
    MqttMessageRecord? prev;
    if (_differs.length > history.length * 2 + 100) _differs.clear();
    for (final m in history) {
      if (field == null || prev == null) {
        out.add((m, prev));
        prev = m;
      } else if (field.isEmpty) {
        final before = prev;
        if (_differs[m.id] ??= describeChange(before, m) != noChange) {
          out.add((m, before));
        }
        prev = m;
      } else {
        // A message without the field says nothing about it.
        final v = DashboardTile.extractField(m, field);
        if (v == null) continue;
        final was = DashboardTile.extractField(prev, field);
        if (was == null || '$was' != '$v') out.add((m, prev));
        prev = m;
      }
    }
    return out;
  }

  Widget _changesMenu(List<MqttMessageRecord> history) {
    final json = history.last.decoded.json;
    final fields = json is Map || json is List
        ? JsonPath.scalarPaths(json!, limit: 40).toList()
        : const <String>[];
    final theme = Theme.of(context);
    return PopupMenuButton<String>(
      initialValue: _changesOf ?? ' ',
      onSelected: (v) => setState(() {
        _changesOf = v == ' ' ? null : v;
        _differs.clear();
        if (_historyScroll.hasClients) _historyScroll.jumpTo(0);
      }),
      itemBuilder: (_) => [
        PopupMenuItem(value: ' ', child: Text(l10n.historyAll)),
        PopupMenuItem(value: '', child: Text(l10n.historyChanges)),
        for (final f in fields)
          PopupMenuItem(value: f, child: Text(l10n.historyChangesOf(f))),
      ],
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(
                switch (_changesOf) {
                  null => l10n.historyAll,
                  '' => l10n.historyChanges,
                  final f => l10n.historyChangesOf(f),
                },
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            Icon(Icons.arrow_drop_down, color: theme.colorScheme.primary),
          ],
        ),
      ),
    );
  }

  Widget _historyTab(TopicNode node, List<MqttMessageRecord> history) {
    final shown = _shown(history);
    final theme = Theme.of(context);
    final gone = node.messageCount - node.history.length;
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
          child: Row(
            children: [
              Flexible(child: _changesMenu(history)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  _changesOf != null && _compare.isEmpty
                      ? l10n.historyShown(shown.length, history.length)
                      : switch (_compare.length) {
                          0 => l10n.holdTwoMessagesToCompareThem,
                          1 => l10n.nowPickTheSecondOne,
                          _ => l10n.twoPickedTheDiffTabCompares,
                        },
                  textAlign: TextAlign.end,
                  style: muted,
                ),
              ),
              if (_compare.isNotEmpty)
                TextButton(
                  onPressed: () => setState(_compare.clear),
                  child: Text(l10n.clear),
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
                final i = shown.indexWhere(
                  (m) => m.$1.id == (key as ValueKey<int>).value,
                );
                return i < 0 ? null : shown.length - 1 - i;
              },
              itemCount: shown.length + 1,
              itemBuilder: (context, i) {
                if (i == shown.length) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      _changesOf != null && shown.length < 2
                          ? l10n.historyNoChange
                          : gone > 0
                          ? l10n.olderMessagesAreNoLongerIn2(Fmt.compact(gone))
                          : l10n.thatIsEverythingReceivedSinceConnecting,
                      style: muted,
                    ),
                  );
                }
                final (m, prev) = shown[shown.length - 1 - i];
                return _historyRow(context, m, prev);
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
    final field = _changesOf ?? '';
    final change = prev == null
        ? null
        : field.isEmpty
        ? describeChange(prev, m)
        : l10n.wasNow(
            field,
            '${DashboardTile.extractField(prev, field)}',
            '${DashboardTile.extractField(m, field)}',
          );
    final wrong = [
      if (m.isBrokenJson) l10n.brokenJson,
      for (final c in session.checks)
        if (c.appliesTo(m)) ...c.problems(m),
    ];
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
                    semanticLabel: l10n.publishedHere,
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
                    semanticLabel: l10n.fromAnEarlierSession,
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
            PayloadLine(m, maxLines: 2),
            if (wrong.isNotEmpty)
              Text(
                wrong.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.colors.danger,
                  fontWeight: FontWeight.w600,
                ),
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
      return EmptyState(
        icon: Icons.difference_outlined,
        title: l10n.nothingToCompareYet,
        message: l10n.theDiffAppearsOnceThisTopic,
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
              l10n.toApart(
                Fmt.time(before.timestamp),
                Fmt.time(after.timestamp),
                Fmt.interval(after.timestamp.difference(before.timestamp)),
              ),
              style: theme.textTheme.bodyMedium,
            ),
            if (_compare.length == 2)
              TextButton(
                onPressed: () => setState(_compare.clear),
                child: Text(l10n.latestTwo),
              ),
          ],
        ),
        const SizedBox(height: 8),
        DiffView(before: before, after: after),
      ],
    );
  }
}

String get noChange => l10n.sameAsBefore;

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

      if (c.removed) return l10n.removed(c.path);
      return c.before == null
          ? '${c.path} ${v(c.after)}'
          : l10n.wasNow(c.path, v(c.before), v(c.after));
    }

    final more = changes.length - 3;
    return '${changes.take(3).map(part).join(', ')}'
        '${more > 0 ? l10n.more2(more) : ''}';
  }
  final n = double.tryParse(a.decoded.text ?? '');
  final m = double.tryParse(b.decoded.text ?? '');
  if (n != null && m != null && n.isFinite && m.isFinite) {
    final d = m - n;
    return '${d > 0 ? '+' : ''}${Fmt.number(d)}';
  }
  return l10n.changed3;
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
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        _Freshness(session: session, node: node, message: m),
        const SizedBox(height: 8),
        PayloadView(
          message: m,
          previous: prev,
          fieldActions: [
            (
              icon: Icons.show_chart,
              label: l10n.chartThisField,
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
              label: l10n.addToDashboard,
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
                showSnack(context, l10n.addedToDashboard);
              },
            ),
            (
              icon: Icons.notifications_none,
              label: l10n.createAlert,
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
              final c when c == noChange => l10n.sameAsTheMessageBefore,
              final c => l10n.before2(
                prev.decoded.isEmpty
                    ? l10n.emptyPlaceholder
                    : PayloadCodec.preview(
                        prev.decoded,
                        prev.payload,
                        maxLength: 80,
                      ),
                c == l10n.changed3 ? '' : ' ($c)',
              ),
            }, style: muted),
          ),
        const SizedBox(height: 20),
        SectionHeader(l10n.message, padding: const EdgeInsets.only(bottom: 6)),
        MessageMetaTable(message: m),
        FactRow(l10n.receivedAt, Fmt.dateTime(m.timestamp)),
        const SizedBox(height: 16),
        SectionHeader(l10n.timing, padding: const EdgeInsets.only(bottom: 6)),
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
        ? l10n.justNow
        : l10n.ago3(Fmt.shortDuration(age));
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
            l10n.savedFromAnEarlierSessionNothing(ago),
            theme.colorScheme.onSurfaceVariant,
          )
        : m.outgoing
        ? (
            Icons.north_east,
            l10n.publishedFromThisApp(ago),
            context.colors.outgoing,
          )
        : m.retain
        ? (
            Icons.inventory_2_outlined,
            l10n.storedByTheBrokerDeliveredWhen(ago),
            theme.colorScheme.onSurfaceVariant,
          )
        : late
        ? (
            Icons.timer_off_outlined,
            l10n.receivedMessagesUsuallyComeEverySo(ago, Fmt.interval(usual)),
            context.colors.warning,
          )
        : (
            Icons.sensors,
            l10n.receivedUsuallyEvery(
              ago,
              usual == null ? 'none' : Fmt.interval(usual),
            ),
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
        FactRow(l10n.messages, '${node.messageCount}'),
        if (gaps.isNotEmpty) ...[
          FactRow(l10n.usualInterval, ms(gaps[gaps.length ~/ 2])),
          FactRow(l10n.shortest, ms(gaps.first)),
          FactRow(l10n.longest, ms(gaps.last)),
          FactRow(l10n.basedOn, l10n.theLastLiveMessages(live.length)),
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

  /// Numbers of each message by id: they don't change.
  final _numbers = <int, Map<String, double>>{};

  @override
  Widget build(BuildContext context) {
    final history = widget.history;
    if (_numbers.length > history.length * 2 + 100) _numbers.clear();
    final fieldsPer = [
      for (final m in history)
        _numbers[m.id] ??= PayloadCodec.numericFields(m.decoded),
    ];
    final keys = <String>{for (final f in fieldsPer) ...f.keys}.toList();
    if (keys.isEmpty) {
      return EmptyState(
        icon: Icons.show_chart,
        title: l10n.nothingToChart,
        message: l10n.numbersOnOffValuesAndNumeric,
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
            style: Theme.of(context).textTheme.bodyLarge,
            key: ValueKey(field),
            initialValue: field,
            isExpanded: true,
            decoration: InputDecoration(labelText: l10n.field),
            items: [
              for (final k in keys)
                DropdownMenuItem(
                  value: k,
                  child: Text(
                    k.isEmpty ? l10n.wholeValue : k,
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
            stat(l10n.latest, values.last),
            stat(l10n.lowest, values.reduce(min)),
            stat(l10n.highest, values.reduce(max)),
            stat(l10n.average, values.reduce((a, b) => a + b) / values.length),
          ],
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 260,
          child: points.length < 2
              ? Center(child: Text(l10n.oneValueSoFar))
              : ValueChart(points: points, stepped: _stepped),
        ),
        const SizedBox(height: 8),
        Text(
          l10n.selectTheLineBreaksWhereNothing(
            points.length,
            gaps ? 'yes' : 'no',
          ),
          style: muted,
        ),
        if ((widget.session.tree.find(widget.topic)?.messageCount ?? 0) >
            history.length)
          Text(l10n.chartOlderGone, style: muted),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(l10n.holdEachValueUntilTheNext),
          subtitle: Text(l10n.forTopicsThatOnlySendChanges),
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
            label: Text(l10n.compareWithOtherTopics),
          ),
        ),
      ],
    );
  }
}
