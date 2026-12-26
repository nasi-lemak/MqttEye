import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/quiet_topics.dart';
import '../../core/sparkplug.dart';
import '../../core/topic_table.dart';
import '../../core/topic_tree.dart';
import '../../core/trouble.dart';
import '../../models/mqtt_message.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/payload_line.dart';
import '../widgets/trouble_view.dart';
import 'export_screen.dart';
import 'publish_tab.dart';
import 'session_screen.dart';
import 'subscriptions_screen.dart';
import 'table_screen.dart';
import 'topic_detail_screen.dart';
import '../../l10n/l10n.dart';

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
      if (!mounted || !TickerMode.valuesOf(context).enabled) return;
      if (session.view.pausedAt == null) session.lookForTrouble();
      if (_rows.isNotEmpty &&
          _query.isEmpty &&
          session.view.pausedAt == null &&
          session.tree.openFirstLook(_rows, DateTime.now())) {
        _recompute = true;
      }
      setState(() {});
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
    _extent =
        MediaQuery.textScalerOf(context).scale(24) +
        (settings.compact ? 16 : 24);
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
                            compact: settings.compact,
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
            TroubleStrip(session: session),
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
                    ? DetailPlaceholder(
                        icon: Icons.touch_app_outlined,
                        text: l10n.selectATopicToSeeIts,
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
          ? l10n.theBrokerRefusedTheSubscriptionTo(refused.single)
          : l10n.theBrokerRefusedSubscriptionsTopicsMay(refused.length),
      action: TextButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SubscriptionsScreen(session: session),
          ),
        ),
        child: Text(l10n.review),
      ),
    );
  }

  Widget _toolbar(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<AppSettings>();
    final tree = session.tree;
    // A phone on its side has width to spare, but no height.
    final low = MediaQuery.sizeOf(context).height < 480;
    final counts = Text(
      '${l10n.topicCount(tree.topicCount, Fmt.compact(tree.topicCount))} · '
      '${l10n.messageCount(tree.receivedMessages, Fmt.compact(tree.receivedMessages))}'
      '${session.isConnected ? ' · ${session.stats.incomingRate(DateTime.now()).toStringAsFixed(1)}/s' : ''}',
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
      ),
    );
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
                  hint: l10n.findATopic,
                  onChanged: _setQuery,
                ),
              ),
              // Beside a topic there is only room for the search.
              if (low && !isWide(context)) ...[
                const SizedBox(width: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 260),
                  child: counts,
                ),
              ],
              PopupMenuButton<Object>(
                icon: Icon(
                  Icons.sort,
                  color: settings.treeSort == TopicSort.name
                      ? null
                      : theme.colorScheme.primary,
                ),
                tooltip: l10n.sortAndExpand,
                onSelected: (v) => setState(() {
                  _recompute = true;
                  if (v is TopicSort) {
                    settings.treeSort = v;
                  } else if (v == 'compact') {
                    settings.compact = !settings.compact;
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
                  CheckedPopupMenuItem(
                    value: 'compact',
                    checked: settings.compact,
                    child: Text(l10n.compactRows),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(value: 'expand', child: Text(l10n.expandAll)),
                  PopupMenuItem(
                    value: 'collapse',
                    child: Text(l10n.collapseAll),
                  ),
                ],
              ),
            ],
          ),
          if (!low)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4, right: 8),
              child: counts,
            ),
          if (tree.messagesOnIgnoredTopics > 0)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4, right: 8),
              child: Text(
                l10n.topicLimitReachedMessagesOnOther(
                  Fmt.compact(tree.maxTopics),
                  Fmt.compact(tree.messagesOnIgnoredTopics),
                ),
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
        title: l10n.noTopicsMatch(_query),
        message: l10n.onlyTopicsAndFriendlyNamesAre,
        action: Wrap(
          alignment: WrapAlignment.center,
          spacing: 8,
          children: [
            FilledButton.tonal(
              onPressed: () =>
                  session.view.searchPayloads(_query, WorkspaceTab.stream),
              child: Text(l10n.searchPayloadsInStream),
            ),
            TextButton(
              onPressed: () {
                _search.clear();
                _setQuery('');
              },
              child: Text(l10n.clear),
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
        title: filters.isEmpty ? l10n.noSubscriptions : l10n.nothingReceivedYet,
        message: filters.isEmpty
            ? l10n.addASubscriptionToChooseWhich
            : l10n.subscribedToTopicsAppearAsSoon(filters),
        action: OutlinedButton(
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SubscriptionsScreen(session: session),
            ),
          ),
          child: Text(l10n.subscriptions),
        ),
      );
    }
    return EmptyState(
      icon: Icons.account_tree_outlined,
      title: l10n.noTopicsYet,
      message: l10n.connectToTheBrokerToBuild,
      action: session.state == SessionState.disconnected
          ? FilledButton(onPressed: session.connect, child: Text(l10n.connect))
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
    final canPublish = !session.isReplay && !session.readOnly;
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
                l10n.copyTopic,
                () => copyToClipboard(context, n.path, what: l10n.topicCopied),
              ),
              if (n.hasValue)
                item(
                  Icons.copy_all,
                  l10n.copyValue,
                  () => copyToClipboard(
                    context,
                    n.last!.decoded.text ?? PayloadCodec.toHex(n.last!.payload),
                    what: l10n.valueCopied,
                  ),
                ),
              item(
                Icons.format_list_bulleted,
                l10n.showInStream,
                () => session.view.showInStream(
                  n.hasChildren ? '${n.path}/#' : n.path,
                  WorkspaceTab.stream,
                ),
              ),
              if (canPublish)
                item(
                  Icons.send_outlined,
                  l10n.publishToThisTopic,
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
                      ? l10n.removeFromDashboard
                      : l10n.addToDashboard,
                  () => togglePinWithUndo(context, session, n.path),
                ),
              item(
                Icons.label_outline,
                session.nameOf(n.path) == null
                    ? l10n.giveItAFriendlyName
                    : l10n.rename2(session.nameOf(n.path)!),
                () => renameTopic(context, session, n.path),
              ),
              if (n.hasChildren) ...[
                item(
                  Icons.table_chart_outlined,
                  l10n.showAsTable,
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
                  l10n.copyBranchAsJson,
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
                  l10n.expandEverythingBelow,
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
                    l10n.requestRebirthFrom(e),
                    () => requestRebirth(context, session, n.path),
                    subtitle: l10n.sparkplugNcmdToGroup(g),
                  ),
              if (canPublish && n.hasValue)
                item(
                  Icons.delete_outline,
                  l10n.deleteRetainedMessage,
                  () => deleteRetainedWithConfirm(context, session, n),
                  danger: true,
                ),
              if (canPublish && n.hasChildren && retainedBelow > 0)
                item(
                  Icons.delete_sweep_outlined,
                  l10n.deleteRetainedBelow(retainedBelow),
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
    required this.compact,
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

  /// Name and value on one line.
  final bool compact;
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
    final Widget? value = last == null
        ? n.hasValue
              ? Text(l10n.noLongerInMemory, style: small)
              : null
        : switch (paused == null ? n.trouble : null) {
            Trouble(:final kind) when kind != TroubleKind.silent => Row(
              children: [
                Icon(
                  Icons.error_outline,
                  size: 14,
                  color: context.colors.danger,
                  semanticLabel: describeTrouble(n.trouble!),
                ),
                const SizedBox(width: 4),
                Expanded(child: PayloadLine(last, size: 12.5, muted: muted)),
              ],
            ),
            _ => PayloadLine(last, size: 12.5, muted: muted),
          };
    final hiddenTrouble = expanded
        ? 0
        : n.subtreeTrouble - (n.trouble == null ? 0 : 1);
    final pinned = widget.session.isPinned(n.path);
    final name = Row(
      mainAxisSize: MainAxisSize.min,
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
        if (alias != null && !widget.compact) ...[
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
        if (pinned) ...[
          const SizedBox(width: 4),
          Icon(
            Icons.push_pin,
            size: 12,
            color: scheme.onSurfaceVariant,
            semanticLabel: l10n.onDashboard,
          ),
        ],
      ],
    );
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
                    tooltip: expanded ? l10n.collapse : l10n.expand,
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
                child: widget.compact
                    ? value == null
                          ? Align(alignment: Alignment.centerLeft, child: name)
                          : NameAndValue(name: name, value: value)
                    : Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [name, ?value],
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
              if (hiddenTrouble > 0) ...[
                const SizedBox(width: 6),
                Semantics(
                  label: l10n.troubleTopics(hiddenTrouble),
                  excludeSemantics: true,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.warning_amber_rounded,
                        size: 15,
                        color: context.colors.warning,
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$hiddenTrouble',
                        style: small?.copyWith(
                          color: context.colors.warning,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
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
    // Counted from now, also while paused: a value that stands still is not
    // from "now".
    final since = DateTime.now().difference(m.timestamp);
    final when = at != null && since.inHours < 24
        ? Fmt.time(m.timestamp, millis: false)
        : since.inSeconds < 1
        ? l10n.nowShort
        : Fmt.shortDuration(since);
    final ago = since.inSeconds < 1
        ? l10n.justNow
        : l10n.ago4(Fmt.shortDuration(since));
    final String tooltip;
    if (m.restored) {
      tooltip = l10n.savedBeforeThisSessionNothingNewer(ago);
    } else if (m.retain) {
      tooltip = l10n.retainedStoredByTheBrokerAnd(ago);
    } else if (late) {
      tooltip = l10n.lastMessageTheyUsuallyComeEvery(ago, Fmt.interval(usual));
    } else {
      tooltip = l10n.received2(ago);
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
              when == l10n.nowShort || at != null ? when : '$when$suffix',
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ],
        ),
      ),
    );
  }
}

String _topicCount(int n) => n == 1 ? l10n.topic2 : l10n.topics(Fmt.compact(n));
