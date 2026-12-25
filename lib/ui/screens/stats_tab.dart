import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/broker_sys.dart';
import '../../core/formatters.dart';
import '../../core/topic_matcher.dart';
import '../../models/connection_profile.dart';
import '../../core/payload_codec.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'topic_detail_screen.dart';

/// Live traffic statistics, broker info and the connection log.
class StatsTab extends StatefulWidget {
  const StatsTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  Timer? _ticker;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final s = session.stats;
    final theme = Theme.of(context);
    final history = s
        .incomingHistory(60, now)
        .map((e) => e.toDouble())
        .toList();
    final busiest = session.tree.busiestTopics(8);
    final uptime = s.uptime(now);

    return CenteredList(
      maxWidth: 900,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    StatusDot(state: session.state),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        stateLabel(session.state),
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    if (uptime != null)
                      Text(
                        Fmt.duration(uptime),
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                _kv(context, 'Broker', session.profile.uri),
                _kv(
                  context,
                  'Protocol',
                  'MQTT ${session.profile.version.label}',
                ),
                if (session.connectedClientId != null)
                  _kv(context, 'Client ID', session.connectedClientId!),
                if (s.latencyMs != null)
                  _kv(context, 'Ping latency', '${s.latencyMs} ms'),
                _kv(context, 'Reconnects', '${s.reconnects}'),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        _TileGrid(
          children: [
            _tile(
              context,
              'Received',
              Fmt.compact(s.messagesIn),
              Icons.south_west,
              context.colors.success,
            ),
            _tile(
              context,
              'Published',
              Fmt.compact(s.messagesOut),
              Icons.north_east,
              context.colors.outgoing,
            ),
            _tile(
              context,
              'Topics',
              Fmt.compact(session.tree.topicCount),
              Icons.account_tree_outlined,
              theme.colorScheme.primary,
            ),
            _tile(
              context,
              'Data in',
              PayloadCodec.formatBytes(s.bytesIn),
              Icons.download,
              context.colors.success,
            ),
            _tile(
              context,
              'Data out',
              PayloadCodec.formatBytes(s.bytesOut),
              Icons.upload,
              context.colors.outgoing,
            ),
            _tile(
              context,
              'Retained',
              Fmt.compact(session.tree.retainedCount),
              Icons.inventory_2_outlined,
              context.colors.warning,
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
          child: Text(
            'History in memory: '
            '${PayloadCodec.formatBytes(session.tree.historyCost)} of at most '
            '${PayloadCodec.formatBytes(session.tree.maxHistoryCost)}.'
            '${session.tree.memoryTrims > 0 ? ' The limit was reached, so older messages were dropped. Every topic keeps its latest value.' : ''}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Messages per second',
                        style: theme.textTheme.titleSmall,
                      ),
                    ),
                    Text(
                      s.incomingRate(now).toStringAsFixed(1),
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${PayloadCodec.formatBytes(s.bytesRate(now).round())}/s · '
                  'peak ${Fmt.compact(history.fold<double>(0, max).round())} msg/s in last 60 s',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Sparkline(values: history, height: 80),
              ],
            ),
          ),
        ),
        if (busiest.isNotEmpty) ...[
          const SectionHeader(
            'Busiest topics',
            padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
          ),
          Card(
            child: Column(
              children: [
                for (final n in busiest)
                  InkWell(
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            TopicDetailScreen(session: session, topic: n.path),
                      ),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  n.path,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTheme.mono(context, size: 12.5),
                                ),
                              ),
                              Text(
                                Fmt.compact(n.messageCount),
                                style: theme.textTheme.labelMedium,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(2),
                            child: LinearProgressIndicator(
                              value:
                                  n.messageCount /
                                  max(1, busiest.first.messageCount),
                              minHeight: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        ..._brokerInfo(context),
        SectionHeader(
          'Connection log',
          padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
          trailing: TextButton(
            onPressed: session.clearEvents,
            child: const Text('Clear'),
          ),
        ),
        Card(
          child: Column(
            children: [
              if (session.events.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text('No events'),
                ),
              for (final e in session.events.toList().reversed.take(100))
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _eventIcon(e.level),
                        size: 16,
                        color: _eventColor(e.level, theme),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        Fmt.time(e.time),
                        style: AppTheme.mono(
                          context,
                          size: 11,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.message,
                          style: theme.textTheme.bodySmall,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  bool get _sysSubscribed => session.profile.subscriptions.any(
    (x) => x.enabled && TopicMatcher.matches(x.filter, r'$SYS/broker/uptime'),
  );

  List<Widget> _brokerInfo(BuildContext context) {
    final theme = Theme.of(context);
    final values = BrokerSys.read(session.tree);
    if (values.isEmpty) {
      if (!session.isConnected || _sysSubscribed) return const [];
      return [
        const SectionHeader(
          r'Broker ($SYS)',
          padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
        ),
        Card(
          child: ListTile(
            leading: const Icon(Icons.dns_outlined),
            title: const Text('See the broker\'s own statistics'),
            subtitle: const Text(
              r'Many brokers (Mosquitto, EMQX…) publish version, uptime, '
              r'clients and load under $SYS, which "#" does not include.',
            ),
            trailing: FilledButton.tonal(
              onPressed: () =>
                  session.addSubscription(SubscriptionSpec(filter: r'$SYS/#')),
              child: const Text('Subscribe'),
            ),
          ),
        ),
      ];
    }
    return [
      const SectionHeader(
        r'Broker ($SYS)',
        padding: EdgeInsets.fromLTRB(4, 20, 4, 8),
      ),
      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              for (final v in values)
                Row(
                  children: [
                    Expanded(child: _kv(context, v.metric.label, v.formatted)),
                    if (v.metric.kind != SysKind.text &&
                        v.metric.kind != SysKind.uptime &&
                        v.history.length >= 3)
                      SizedBox(
                        width: 72,
                        child: Sparkline(
                          values: v.history.length > 60
                              ? v.history.sublist(v.history.length - 60)
                              : v.history,
                          height: 18,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ),
    ];
  }

  IconData _eventIcon(EventLevel l) => switch (l) {
    EventLevel.success => Icons.check_circle_outline,
    EventLevel.warning => Icons.warning_amber_outlined,
    EventLevel.error => Icons.error_outline,
    EventLevel.info => Icons.info_outline,
  };

  Color _eventColor(EventLevel l, ThemeData theme) => switch (l) {
    EventLevel.success => context.colors.success,
    EventLevel.warning => context.colors.warning,
    EventLevel.error => context.colors.danger,
    EventLevel.info => theme.colorScheme.outline,
  };

  Widget _kv(BuildContext context, String k, String v) => FactRow(k, v);

  Widget _tile(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: color),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Text(
              label,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Equal columns whose rows are as tall as their tallest tile.
class _TileGrid extends StatelessWidget {
  const _TileGrid({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    return LayoutBuilder(
      builder: (context, box) {
        final columns = box.maxWidth / scale < 280
            ? 2
            : box.maxWidth / scale > 700
            ? 6
            : 3;
        return Column(
          children: [
            for (var i = 0; i < children.length; i += columns)
              Padding(
                padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = i; c < i + columns; c++) ...[
                        if (c > i) const SizedBox(width: 10),
                        Expanded(
                          child: c < children.length
                              ? children[c]
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
