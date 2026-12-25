import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/quiet_topics.dart';
import '../../core/sparkplug.dart';
import '../../core/topic_table.dart';
import '../../core/topic_tree.dart';
import '../../models/mqtt_message.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'export_screen.dart';
import 'publish_tab.dart';
import 'session_screen.dart';
import 'subscriptions_screen.dart';
import 'table_screen.dart';
import 'topic_detail_screen.dart';

/// Hierarchical topic browser with the latest value of every topic.
class TopicTreeTab extends StatefulWidget {
  const TopicTreeTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<TopicTreeTab> createState() => _TopicTreeTabState();
}

class _TopicTreeTabState extends State<TopicTreeTab> {
  late final _search = TextEditingController(text: session.view.topicQuery);
  late final _scroll = ScrollController(
    initialScrollOffset: session.view.topicScroll,
  );
  Timer? _clock;

  /// Rows on screen. While paused they stay as they are, except for what the
  /// user opens or closes.
  List<TreeRow> _rows = const [];
  bool _wasPaused = false;
  bool _recompute = true;
  double _extent = 48;

  BrokerSession get session => widget.session;
  String get _query => session.view.topicQuery;

  @override
  void initState() {
    super.initState();
    session.view.addListener(_viewChanged);
    _scroll.addListener(() => session.view.topicScroll = _scroll.offset);
    // Ages keep counting when nothing arrives.
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    session.view.removeListener(_viewChanged);
    _search.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _viewChanged() {
    if (!mounted) return;
    setState(() {
      if (_search.text != _query) _search.text = _query;
      _recompute = true;
    });
  }

  void _setQuery(String q) => setState(() {
    session.view.topicQuery = q;
    _recompute = true;
  });

  /// Brings the topic in `view.reveal` into sight.
  void _reveal() {
    final topic = session.view.reveal;
    if (topic == null) return;
    session.view.reveal = null;
    if (!session.tree.reveal(topic)) return;
    final rows = _visible(context.read<AppSettings>());
    _rows = rows;
    final i = rows.indexWhere((r) => r.node.path == topic);
    if (i < 0) return;
    session.view.selectedTopic = topic;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      final p = _scroll.position;
      _scroll.jumpTo(
        (i * _extent - p.viewportDimension / 3).clamp(0, p.maxScrollExtent),
      );
    });
  }

  List<TreeRow> _visible(AppSettings settings) {
    final rows = session.tree.visibleRows(
      query: _query,
      sort: settings.treeSort,
      names: session.topicNames,
    );
    final paused = session.view.pausedAt;
    if (settings.showSysTopics && paused == null) return rows;
    return [
      for (final r in rows)
        if ((settings.showSysTopics || !r.node.path.startsWith(r'$')) &&
            (paused == null || !(r.node.firstSeen?.isAfter(paused) ?? false)))
          r,
    ];
  }

  /// Takes over the current rows, keeping the first visible one in place when
  /// topics appeared above it.
  void _updateRows(AppSettings settings) {
    final next = _visible(settings);
    if (identical(next, _rows)) return;
    if (_scroll.hasClients &&
        _scroll.offset > 0 &&
        !_recompute &&
        settings.treeSort == TopicSort.name &&
        next.length != _rows.length) {
      final top = (_scroll.offset / _extent).floor();
      if (top < _rows.length) {
        final node = _rows[top].node;
        final now = next.indexWhere((r) => identical(r.node, node));
        if (now >= 0 && now != top) {
          _scroll.position.correctBy((now - top) * _extent);
        }
      }
    }
    _rows = next;
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppSettings>();
    // Rows grow with the font instead of clipping it.
    _extent = MediaQuery.textScalerOf(context).scale(24) + 24;
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        final paused = session.view.pausedAt != null;
        _reveal();
        if (!paused || _recompute || !_wasPaused) _updateRows(settings);
        _wasPaused = paused;
        _recompute = false;
        final wide = isWide(context);
        final selected = session.view.selectedTopic;
        final list = Column(
          children: [
            _toolbar(context),
            if (session.refusedSubscriptions.isNotEmpty) _refused(context),
            Expanded(
              child: _rows.isEmpty
                  ? _empty()
                  : Scrollbar(
                      controller: _scroll,
                      child: ListView.builder(
                        key: const PageStorageKey('topics'),
                        controller: _scroll,
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        itemCount: _rows.length,
                        itemExtent: _extent,
                        padding: const EdgeInsets.only(bottom: 24),
                        itemBuilder: (context, i) {
                          final r = _rows[i];
                          return _TopicRow(
                            key: ValueKey(r.node.path),
                            row: r,
                            session: session,
                            pausedAt: session.view.pausedAt,
                            searching: _query.isNotEmpty,
                            highlight: settings.highlightUpdates && !paused,
                            onToggle: () => setState(() {
                              session.tree.setRowExpanded(r, !r.node.expanded);
                              _recompute = true;
                            }),
                            onOpen: () => _open(r.node),
                            onLongPress: () => _showActions(r.node),
                            selected: selected == r.node.path,
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
        if (!wide) return list;
        // Tablet: tree and topic details side by side.
        return LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              SizedBox(
                width: (box.maxWidth * 0.42).clamp(320, 560),
                child: list,
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: selected == null
                    ? const DetailPlaceholder(
                        icon: Icons.touch_app_outlined,
                        text: 'Select a topic to see its value, history and chart',
                      )
                    : TopicDetailScreen(
                        key: ValueKey(selected),
                        session: session,
                        topic: selected,
                        embedded: true,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _refused(BuildContext context) {
    final refused = session.refusedSubscriptions;
    return StatusStrip(
      icon: Icons.block,
      color: context.colors.warning,
      text: refused.length == 1
          ? 'The broker refused the subscription to ${refused.single}. '
                'Topics may be missing.'
          : 'The broker refused ${refused.length} subscriptions. '
                'Topics may be missing.',
      action: TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubscriptionsScreen(session: session),
          ),
        ),
        child: const Text('Review'),
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<AppSettings>();
    final tree = session.tree;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FilterField(
                  controller: _search,
                  hint: 'Find a topic',
                  onChanged: _setQuery,
                ),
              ),
              PopupMenuButton<Object>(
                icon: Icon(
                  Icons.sort,
                  color: settings.treeSort == TopicSort.name
                      ? null
                      : theme.colorScheme.primary,
                ),
                tooltip: 'Sort and expand',
                onSelected: (v) => setState(() {
                  _recompute = true;
                  if (v is TopicSort) {
                    settings.treeSort = v;
                  } else {
                    session.tree.setExpandedAll(v == 'expand');
                  }
                }),
                itemBuilder: (_) => [
                  for (final s in TopicSort.values)
                    CheckedPopupMenuItem(
                      value: s,
                      checked: s == settings.treeSort,
                      child: Text(s.label),
                    ),
                  const PopupMenuDivider(),
                  const PopupMenuItem(
                    value: 'expand',
                    child: Text('Expand all'),
                  ),
                  const PopupMenuItem(
                    value: 'collapse',
                    child: Text('Collapse all'),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 8),
            child: Text(
              '${Fmt.count(tree.topicCount, 'topic')} · '
              '${Fmt.count(tree.totalMessages, 'message')}'
              '${session.isConnected ? ' · ${session.stats.incomingRate(DateTime.now()).toStringAsFixed(1)}/s' : ''}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (tree.messagesOnIgnoredTopics > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4, right: 8),
              child: Text(
                'Topic limit reached (${Fmt.compact(tree.maxTopics)}). '
                '${Fmt.compact(tree.messagesOnIgnoredTopics)} messages on '
                'other topics are only in the stream. Subscribe to fewer '
                'topics to see them here.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: context.colors.warning,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _empty() {
    if (_query.isNotEmpty) {
      return EmptyState(
        icon: Icons.search_off,
        title: 'No topics match "$_query"',
        message: 'Only topics and friendly names are searched here.',
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: () =>
                  session.view.searchPayloads(_query, WorkspaceTab.stream),
              child: const Text('Search payloads in Stream'),
            ),
            TextButton(
              onPressed: () {
                _search.clear();
                _setQuery('');
              },
              child: const Text('Clear'),
            ),
          ],
        ),
      );
    }
    if (session.isConnected) {
      final filters = session.profile.subscriptions
          .where((s) => s.enabled)
          .map((s) => s.filter)
          .join(', ');
      return EmptyState(
        icon: Icons.hourglass_empty,
        title: filters.isEmpty ? 'No subscriptions' : 'Nothing received yet',
        message: filters.isEmpty
            ? 'Add a subscription to choose which topics to receive.'
            : 'Subscribed to $filters. Topics appear as soon as something '
                  'is published to them.',
        action: OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubscriptionsScreen(session: session),
            ),
          ),
          child: const Text('Subscriptions'),
        ),
      );
    }
    return EmptyState(
      icon: Icons.account_tree_outlined,
      title: 'No topics yet',
      message: 'Connect to the broker to build the topic tree.',
      action: session.state == SessionState.disconnected
          ? FilledButton(
              onPressed: session.connect,
              child: const Text('Connect'),
            )
          : null,
    );
  }

  void _open(TopicNode n) {
    if (isWide(context)) {
      setState(() => session.view.selectedTopic = n.path);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => TopicDetailScreen(session: session, topic: n.path),
      ),
    );
  }

  Future<void> _showActions(TopicNode n) async {
    final retainedBelow = n.descendants().where((d) => d.knownRetained).length;
    final canPublish = !session.isReplay && !session.profile.readOnly;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        ListTile item(
          IconData icon,
          String title,
          VoidCallback run, {
          String? subtitle,
          bool danger = false,
        }) => ListTile(
          leading: Icon(icon, color: danger ? context.colors.danger : null),
          title: Text(title),
          subtitle: subtitle == null ? null : Text(subtitle),
          onTap: () {
            Navigator.pop(ctx);
            run();
          },
        );
        return SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Text(n.path, style: AppTheme.mono(context, size: 14)),
              ),
              item(
                Icons.copy,
                'Copy topic',
                () => copyToClipboard(context, n.path, what: 'Topic copied'),
              ),
              if (n.hasValue)
                item(
                  Icons.copy_all,
                  'Copy value',
                  () => copyToClipboard(
                    context,
                    n.last!.decoded.text ?? PayloadCodec.toHex(n.last!.payload),
                    what: 'Value copied',
                  ),
                ),
              item(
                Icons.format_list_bulleted,
                'Show in Stream',
                () => session.view.showInStream(
                  n.hasChildren ? '${n.path}/#' : n.path,
                  WorkspaceTab.stream,
                ),
              ),
              if (canPublish)
                item(
                  Icons.send_outlined,
                  'Publish to this topic',
                  () => showPublishSheet(
                    context,
                    session,
                    topic: n.path,
                    fromMessage: n.last,
                    keepDraft: true,
                  ),
                ),
              if (n.hasValue)
                item(
                  session.isPinned(n.path)
                      ? Icons.push_pin
                      : Icons.push_pin_outlined,
                  session.isPinned(n.path)
                      ? 'Remove from dashboard'
                      : 'Add to dashboard',
                  () => togglePinWithUndo(context, session, n.path),
                ),
              item(
                Icons.label_outline,
                session.nameOf(n.path) == null
                    ? 'Give it a friendly name'
                    : 'Rename "${session.nameOf(n.path)}"',
                () => renameTopic(context, session, n.path),
              ),
              if (n.hasChildren) ...[
                item(
                  Icons.table_chart_outlined,
                  'Show as table',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TableScreen(
                        session: session,
                        filter: TopicTable.suggestFilter(n),
                      ),
                    ),
                  ),
                ),
                item(
                  Icons.data_object,
                  'Copy branch as JSON…',
                  () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => ExportScreen(
                        source: ExportSource.branch([
                          for (final t in n.descendants()) ?t.last,
                        ], topic: n.path),
                        formats: const [ExportFormat.branch],
                        copy: true,
                      ),
                    ),
                  ),
                ),
                item(
                  Icons.unfold_more,
                  'Expand everything below',
                  () => setState(() {
                    session.tree.setExpandedAll(true, from: n);
                    _recompute = true;
                  }),
                ),
              ],
              if (canPublish)
                if (SparkplugTopic.edgeNodeOf(n.path) case (final g, final e))
                  item(
                    Icons.restart_alt,
                    'Request rebirth from $e',
                    () => requestRebirth(context, session, n.path),
                    subtitle: 'Sparkplug NCMD to group $g',
                  ),
              if (canPublish && n.hasValue)
                item(
                  Icons.delete_outline,
                  'Delete retained message',
                  () => deleteRetainedWithConfirm(context, session, n),
                  danger: true,
                ),
              if (canPublish && n.hasChildren && retainedBelow > 0)
                item(
                  Icons.delete_sweep_outlined,
                  'Delete $retainedBelow retained below',
                  () => deleteRetainedWithConfirm(
                    context,
                    session,
                    n,
                    subtree: true,
                  ),
                  danger: true,
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TopicRow extends StatefulWidget {
  const _TopicRow({
    super.key,
    required this.row,
    required this.session,
    required this.pausedAt,
    required this.searching,
    required this.highlight,
    required this.onToggle,
    required this.onOpen,
    required this.onLongPress,
    this.selected = false,
  });

  final TreeRow row;
  final BrokerSession session;
  final DateTime? pausedAt;
  final bool searching;
  final bool highlight;
  final VoidCallback onToggle;
  final VoidCallback onOpen;
  final VoidCallback onLongPress;
  final bool selected;

  @override
  State<_TopicRow> createState() => _TopicRowState();
}

class _TopicRowState extends State<_TopicRow>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flash = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );
  int? _seen;

  @override
  void initState() {
    super.initState();
    _seen = widget.row.node.last?.id;
  }

  @override
  void didUpdateWidget(_TopicRow old) {
    super.didUpdateWidget(old);
    // Only a topic's own value flashes. Branches would never stop.
    final id = widget.row.node.last?.id;
    if (widget.highlight &&
        id != null &&
        id != _seen &&
        !MediaQuery.disableAnimationsOf(context)) {
      _flash.forward(from: 0);
    }
    _seen = id;
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.row.node;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final expanded = widget.searching || n.expanded;
    final paused = widget.pausedAt;
    final MqttMessageRecord? last = paused == null ? n.last : n.valueAt(paused);
    final alias = widget.session.nameOf(n.path);
    final muted = last?.restored ?? false;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final value = last == null
        ? (n.hasValue ? '(no longer in memory)' : null)
        : last.decoded.isEmpty
        ? '(empty)'
        : PayloadCodec.summary(last.decoded, last.payload, maxLength: 80);
    // Deep trees keep room for text: indentation stops growing.
    final indent = 14.0 * widget.row.depth.clamp(0, 8);

    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) => ColoredBox(
        color: _flash.value < 1
            ? scheme.primary.withValues(alpha: 0.16 * (1 - _flash.value))
            : widget.selected
            ? scheme.primaryContainer
            : Colors.transparent,
        child: child,
      ),
      child: InkWell(
        onTap: n.hasValue ? widget.onOpen : widget.onToggle,
        onLongPress: widget.onLongPress,
        child: Padding(
          padding: EdgeInsets.only(left: 4 + indent, right: 12),
          child: Row(
            children: [
              if (n.hasChildren)
                SizedBox(
                  width: 40,
                  height: double.infinity,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    tooltip: expanded ? 'Collapse' : 'Expand',
                    icon: Icon(
                      expanded ? Icons.expand_more : Icons.chevron_right,
                      size: 22,
                    ),
                    onPressed: widget.searching ? null : widget.onToggle,
                  ),
                )
              else
                const SizedBox(width: 40),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: TopicText(
                            alias ?? widget.row.label,
                            style: alias != null
                                ? theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  )
                                : AppTheme.mono(
                                    context,
                                    size: 13.5,
                                    color: scheme.onSurface,
                                    weight: n.hasValue ? FontWeight.w600 : null,
                                  ),
                          ),
                        ),
                        if (alias != null) ...[
                          const SizedBox(width: 6),
                          Flexible(
                            child: TopicText(
                              widget.row.label,
                              style: AppTheme.mono(
                                context,
                                size: 11.5,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                        if (widget.session.isPinned(n.path)) ...[
                          const SizedBox(width: 4),
                          Icon(
                            Icons.push_pin,
                            size: 12,
                            color: scheme.onSurfaceVariant,
                            semanticLabel: 'On dashboard',
                          ),
                        ],
                      ],
                    ),
                    if (value != null)
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.mono(
                          context,
                          size: 12.5,
                          color: muted ? scheme.outline : scheme.primary,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (last != null)
                TopicAge(
                  session: widget.session,
                  node: n,
                  message: last,
                  at: paused,
                ),
              if (n.hasChildren)
                Padding(
                  padding: const EdgeInsets.only(left: 6),
                  child: Text(
                    // With its unit: ages stand in the same column.
                    _topicCount(n.subtreeTopicCount - (n.hasValue ? 1 : 0)),
                    style: small,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// When a value arrived, and whether it is live, stored by the broker, or
/// left over from the last time the app ran.
class TopicAge extends StatelessWidget {
  const TopicAge({
    super.key,
    required this.session,
    required this.node,
    required this.message,
    this.at,
    this.suffix = '',
  });

  /// Added after the time, e.g. ` ago`.
  final String suffix;
  final BrokerSession session;
  final TopicNode node;
  final MqttMessageRecord message;

  /// Moment to compare with (while paused), or null for now.
  final DateTime? at;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = message;
    final age = (at ?? DateTime.now()).difference(m.timestamp);
    final usual = m.restored || m.retain
        ? null
        : QuietTopics.usualInterval(node, recent: 20);
    final late =
        usual != null &&
        QuietTopic(
          node,
          age,
          usual,
          observed: session.observedSilence(node.path, m.timestamp, at: at),
        ).isOverdue;
    final when = age.inSeconds < 1 ? 'now' : Fmt.shortDuration(age);
    final ago = when == 'now' ? 'just now' : '$when ago';
    final String tooltip;
    if (m.restored) {
      tooltip = 'Saved $ago, before this session. Nothing newer received.';
    } else if (m.retain) {
      tooltip =
          'Retained: stored by the broker and delivered $ago. The '
          'broker does not say when it was published.';
    } else if (late) {
      tooltip =
          'Last message $ago; they usually come every '
          '${Fmt.interval(usual)}.';
    } else {
      tooltip = 'Received $ago';
    }
    final color = late
        ? context.colors.warning
        : theme.colorScheme.onSurfaceVariant;
    return Tooltip(
      message: tooltip,
      child: Semantics(
        label: tooltip,
        excludeSemantics: true,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (m.restored)
              Icon(Icons.history, size: 13, color: color)
            else if (m.retain)
              Icon(Icons.inventory_2_outlined, size: 13, color: color)
            else if (late)
              Icon(Icons.timer_off_outlined, size: 13, color: color),
            const SizedBox(width: 3),
            Text(
              when == 'now' ? when : '$when$suffix',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

String _topicCount(int n) => n == 1 ? '1 topic' : '${Fmt.compact(n)} topics';
