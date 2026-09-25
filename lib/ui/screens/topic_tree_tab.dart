import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/sparkplug.dart';
import '../../core/topic_table.dart';
import '../../core/tree_export.dart';
import '../../core/topic_tree.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'publish_tab.dart';
import 'table_screen.dart';
import 'topic_detail_screen.dart';

/// MQTT Explorer style hierarchical topic browser.
class TopicTreeTab extends StatefulWidget {
  const TopicTreeTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<TopicTreeTab> createState() => _TopicTreeTabState();
}

class _TopicTreeTabState extends State<TopicTreeTab>
    with AutomaticKeepAliveClientMixin {
  final _search = TextEditingController();
  String _query = '';

  BrokerSession get session => widget.session;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final settings = context.watch<AppSettings>();
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        var nodes = session.tree.visibleNodes(
          query: _query,
          sort: settings.treeSort,
          names: session.topicNames,
        );
        if (!settings.showSysTopics) {
          nodes = nodes.where((n) => !n.path.startsWith(r'$')).toList();
        }
        final list = Column(
          children: [
            _toolbar(context),
            Expanded(
              child: nodes.isEmpty
                  ? _empty()
                  : Scrollbar(
                      child: ListView.builder(
                        itemCount: nodes.length,
                        itemExtent: 48,
                        padding: const EdgeInsets.only(bottom: 24),
                        itemBuilder: (context, i) {
                          final n = nodes[i];
                          return _TopicRow(
                            key: ValueKey(n.path),
                            node: n,
                            session: session,
                            searching: _query.isNotEmpty,
                            highlight: settings.highlightUpdates,
                            onToggle: () => setState(
                              () => session.tree.setExpanded(n, !n.expanded),
                            ),
                            onOpen: () => _open(n),
                            onLongPress: () => _showActions(n),
                            selected: _selected == n.path,
                          );
                        },
                      ),
                    ),
            ),
          ],
        );
        if (!isWide(context)) return list;
        // Tablet: tree and topic details side by side.
        return LayoutBuilder(
          builder: (context, box) => Row(
            children: [
              SizedBox(
                width: (box.maxWidth * 0.42).clamp(320, 520),
                child: list,
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: _selected == null
                    ? const DetailPlaceholder(
                        icon: Icons.touch_app_outlined,
                        text: 'Select a topic to see its value, history and chart',
                      )
                    : TopicDetailScreen(
                        key: ValueKey(_selected),
                        session: session,
                        topic: _selected!,
                        embedded: true,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Topic shown in the detail pane on tablets.
  String? _selected;

  Widget _toolbar(BuildContext context) {
    final theme = Theme.of(context);
    final settings = context.watch<AppSettings>();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _search,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: 'Filter topics',
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                            ),
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              ),
              PopupMenuButton<TopicSort>(
                icon: Icon(
                  Icons.sort,
                  color: settings.treeSort == TopicSort.name
                      ? null
                      : theme.colorScheme.primary,
                ),
                tooltip: 'Sort: ${settings.treeSort.label}',
                initialValue: settings.treeSort,
                onSelected: (v) => settings.treeSort = v,
                itemBuilder: (_) => [
                  for (final s in TopicSort.values)
                    CheckedPopupMenuItem(
                      value: s,
                      checked: s == settings.treeSort,
                      child: Text(s.label),
                    ),
                ],
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.unfold_more),
                tooltip: 'Expand / collapse',
                onSelected: (v) => setState(() {
                  session.tree.setExpandedAll(v == 'expand');
                }),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'expand', child: Text('Expand all')),
                  PopupMenuItem(value: 'collapse', child: Text('Collapse all')),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4, right: 8),
            child: Row(
              children: [
                Text(
                  '${Fmt.compact(session.tree.topicCount)} topics · '
                  '${Fmt.compact(session.tree.totalMessages)} messages · '
                  '${Fmt.compact(session.tree.retainedCount)} retained',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _empty() {
    if (_query.isNotEmpty) {
      return const EmptyState(
        icon: Icons.search_off,
        title: 'No topics match the filter',
      );
    }
    if (session.isConnected) {
      final filters = session.profile.subscriptions
          .where((s) => s.enabled)
          .map((s) => s.filter)
          .join(', ');
      return EmptyState(
        icon: Icons.hourglass_empty,
        title: 'Waiting for messages…',
        message: filters.isEmpty
            ? 'You are not subscribed to anything yet.'
            : 'Subscribed to $filters',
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
      setState(() => _selected = n.path);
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
    final retainedBelow = n
        .descendants()
        .where((d) => d.last?.retain ?? false)
        .length;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                n.path,
                style: AppTheme.mono(context, size: 14),
                textAlign: TextAlign.center,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.label_outline),
              title: Text(
                session.nameOf(n.path) == null
                    ? 'Give it a friendly name'
                    : 'Rename "${session.nameOf(n.path)}"',
              ),
              onTap: () => Navigator.pop(ctx, 'rename'),
            ),
            ListTile(
              leading: const Icon(Icons.copy),
              title: const Text('Copy topic'),
              onTap: () => Navigator.pop(ctx, 'copy'),
            ),
            if (n.hasValue)
              ListTile(
                leading: const Icon(Icons.copy_all),
                title: const Text('Copy value'),
                onTap: () => Navigator.pop(ctx, 'copyValue'),
              ),
            ListTile(
              leading: const Icon(Icons.send_outlined),
              title: const Text('Publish to topic'),
              onTap: () => Navigator.pop(ctx, 'publish'),
            ),
            ListTile(
              leading: Icon(
                session.isPinned(n.path)
                    ? Icons.push_pin
                    : Icons.push_pin_outlined,
              ),
              title: Text(
                session.isPinned(n.path)
                    ? 'Remove from dashboard'
                    : 'Add to dashboard',
              ),
              onTap: () => Navigator.pop(ctx, 'pin'),
            ),
            if (SparkplugTopic.edgeNodeOf(n.path) case (final g, final e))
              ListTile(
                leading: const Icon(Icons.restart_alt),
                title: Text('Request rebirth from $e'),
                subtitle: Text('Sparkplug NCMD to group $g'),
                onTap: () => Navigator.pop(ctx, 'rebirth'),
              ),
            if (n.hasChildren)
              ListTile(
                leading: const Icon(Icons.data_object),
                title: const Text('Copy branch as JSON'),
                onTap: () => Navigator.pop(ctx, 'copyJson'),
              ),
            if (n.hasChildren)
              ListTile(
                leading: const Icon(Icons.table_chart_outlined),
                title: const Text('Show as table'),
                onTap: () => Navigator.pop(ctx, 'table'),
              ),
            if (n.hasChildren)
              ListTile(
                leading: const Icon(Icons.unfold_more),
                title: const Text('Expand everything below'),
                onTap: () => Navigator.pop(ctx, 'expand'),
              ),
            if (n.last?.retain ?? false)
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: AppTheme.danger,
                ),
                title: const Text('Delete retained message'),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
            if (n.hasChildren && retainedBelow > 0)
              ListTile(
                leading: const Icon(
                  Icons.delete_sweep_outlined,
                  color: AppTheme.danger,
                ),
                title: Text('Delete $retainedBelow retained below'),
                onTap: () => Navigator.pop(ctx, 'deleteTree'),
              ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    switch (action) {
      case 'rebirth':
        await requestRebirth(context, session, n.path);
      case 'copyJson':
        await copyToClipboard(
          context,
          TreeExport.toText(n),
          what: 'Copied ${n.subtreeTopicCount} topics as JSON',
        );
      case 'table':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TableScreen(
              session: session,
              filter: TopicTable.suggestFilter(n),
            ),
          ),
        );
      case 'rename':
        await renameTopic(context, session, n.path);
      case 'copy':
        await copyToClipboard(context, n.path, what: 'Topic copied');
      case 'copyValue':
        await copyToClipboard(
          context,
          n.last!.decoded.text ?? PayloadCodec.toHex(n.last!.payload),
          what: 'Value copied',
        );
      case 'publish':
        await showPublishSheet(
          context,
          session,
          topic: n.path,
          fromMessage: n.last,
        );
      case 'pin':
        session.togglePin(n.path);
      case 'expand':
        setState(() => session.tree.setExpandedAll(true, from: n));
      case 'delete':
        await _deleteRetained(n, subtree: false);
      case 'deleteTree':
        await _deleteRetained(n, subtree: true);
    }
  }

  Future<void> _deleteRetained(TopicNode n, {required bool subtree}) async {
    if (!session.isConnected) {
      showSnack(
        context,
        'Connect first to delete retained messages',
        error: true,
      );
      return;
    }
    final settings = context.read<AppSettings>();
    if (settings.confirmDestructive &&
        !await confirm(
          context,
          title: subtree
              ? 'Delete retained messages below ${n.path}?'
              : 'Delete retained message?',
          message:
              'Publishes an empty retained message to '
              '${subtree ? 'every retained topic in this subtree' : n.path}. '
              'This removes it from the broker for all clients.',
          confirmLabel: 'Delete',
          destructive: true,
        )) {
      return;
    }
    try {
      if (subtree) {
        final count = session.deleteRetainedSubtree(n);
        if (mounted) showSnack(context, 'Deleted $count retained message(s)');
      } else {
        session.deleteRetained(n.path);
      }
    } catch (e) {
      if (mounted) showSnack(context, '$e', error: true);
    }
  }
}

class _TopicRow extends StatefulWidget {
  const _TopicRow({
    super.key,
    required this.node,
    required this.session,
    required this.searching,
    required this.highlight,
    required this.onToggle,
    required this.onOpen,
    required this.onLongPress,
    this.selected = false,
  });

  final TopicNode node;
  final BrokerSession session;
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
    duration: const Duration(milliseconds: 900),
    value: 1,
  );
  DateTime? _seen;

  @override
  void initState() {
    super.initState();
    _seen = widget.node.subtreeUpdatedAt;
  }

  @override
  void didUpdateWidget(_TopicRow old) {
    super.didUpdateWidget(old);
    final t = widget.node.subtreeUpdatedAt;
    if (widget.highlight && t != null && t != _seen) {
      _flash.forward(from: 0);
    }
    _seen = t;
  }

  @override
  void dispose() {
    _flash.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.node;
    final theme = Theme.of(context);
    final expanded = widget.searching || n.expanded;
    final last = n.last;
    final pinned = widget.session.isPinned(n.path);
    final alias = widget.session.nameOf(n.path);

    final nameStyle = AppTheme.mono(
      context,
      size: 14,
      color: n.hasChildren
          ? theme.colorScheme.onSurface
          : theme.colorScheme.primary,
    );

    return AnimatedBuilder(
      animation: _flash,
      builder: (context, child) => Container(
        color: _flash.value >= 1
            ? (widget.selected
                  ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
                  : null)
            : AppTheme.flash.withValues(alpha: 0.28 * (1 - _flash.value)),
        child: child,
      ),
      child: InkWell(
        onTap: n.hasValue ? widget.onOpen : widget.onToggle,
        onLongPress: widget.onLongPress,
        child: Padding(
          padding: EdgeInsets.only(left: 4.0 + n.depth * 16, right: 12),
          child: Row(
            children: [
              SizedBox(
                width: 32,
                child: n.hasChildren
                    ? IconButton(
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        icon: AnimatedRotation(
                          turns: expanded ? 0.25 : 0,
                          duration: const Duration(milliseconds: 150),
                          child: const Icon(Icons.chevron_right, size: 20),
                        ),
                        onPressed: widget.searching ? null : widget.onToggle,
                      )
                    : Center(
                        child: Container(
                          width: 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.outline,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
              ),
              Flexible(
                flex: 0,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 220),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        if (alias != null) ...[
                          TextSpan(
                            text: alias,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: nameStyle.color,
                            ),
                          ),
                          const TextSpan(text: '  '),
                        ],
                        TextSpan(
                          text: n.name.isEmpty ? '∅' : n.name,
                          style: alias == null
                              ? nameStyle
                              : AppTheme.mono(
                                  context,
                                  size: 11,
                                  color: theme.colorScheme.outline,
                                ),
                        ),
                      ],
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              if (last != null) ...[
                Text(
                  ' = ',
                  style: AppTheme.mono(
                    context,
                    size: 13,
                    color: theme.colorScheme.outline,
                  ),
                ),
                Expanded(
                  child: Text(
                    last.decoded.isEmpty
                        ? '(empty)'
                        : PayloadCodec.preview(
                            last.decoded,
                            last.payload,
                            maxLength: 80,
                          ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.mono(
                      context,
                      size: 12.5,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ] else
                const Spacer(),
              const SizedBox(width: 6),
              if (pinned)
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(
                    Icons.push_pin,
                    size: 14,
                    color: theme.colorScheme.primary,
                  ),
                ),
              if (last?.retain ?? false)
                const Padding(
                  padding: EdgeInsets.only(right: 4),
                  child: RetainTag(),
                ),
              if (n.hasChildren)
                Tooltip(
                  message:
                      '${n.subtreeTopicCount} topics, '
                      '${n.subtreeMessageCount} messages',
                  child: Text(
                    '${Fmt.compact(n.subtreeTopicCount)} topic${n.subtreeTopicCount == 1 ? '' : 's'} · '
                    '${Fmt.compact(n.subtreeMessageCount)} msgs',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.outline,
                    ),
                  ),
                )
              else if (n.messageCount > 1)
                Text(
                  Fmt.compact(n.messageCount),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
