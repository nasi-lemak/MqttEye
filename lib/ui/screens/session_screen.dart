import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../../services/keep_alive.dart';
import '../../services/session_manager.dart';
import '../../core/topic_matcher.dart';
import '../theme.dart';
import '../../l10n/l10n.dart';
import '../widgets/common.dart';
import 'profile_editor_screen.dart';
import 'map_screen.dart';
import 'publish_tab.dart';
import 'quiet_topics_screen.dart';
import 'responders_screen.dart';
import 'stats_tab.dart';
import 'table_screen.dart';
import 'stream_tab.dart';
import 'subscriptions_screen.dart';
import 'topic_tree_tab.dart';
import 'alerts_screen.dart';
import 'baselines_screen.dart';
import 'checks_screen.dart';
import 'compare_screen.dart';
import 'dashboard_tab.dart';
import 'decoders_screen.dart';
import 'devices_screen.dart';
import 'diagnostics_screen.dart';

/// The main workspace for one broker connection.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.session, this.initialTab = 0});
  final BrokerSession session;

  /// 0 topics, 1 stream, 2 publish, 3 dashboard, 4 stats.
  final int initialTab;

  static const dashboardTab = 3;

  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late int _tab = widget.initialTab;
  final _contentKey = GlobalKey();

  BrokerSession get session => widget.session;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      TopicTreeTab(session: session),
      StreamTab(session: session),
      PublishTab(session: session),
      DashboardTab(session: session),
      StatsTab(session: session),
    ];

    final wide = isWide(context);
    final Widget content = Column(
      children: [
        ListenableBuilder(
          listenable: session,
          builder: (context, _) => _ConnectionBanner(session: session),
        ),
        ListenableBuilder(
          listenable: session,
          builder: (context, _) {
            final r = session.recording;
            if (r == null) return const SizedBox.shrink();
            return Container(
              width: double.infinity,
              color: AppTheme.danger.withValues(alpha: 0.14),
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
              child: Row(
                children: [
                  const Icon(
                    Icons.fiber_manual_record,
                    size: 12,
                    color: AppTheme.danger,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Recording ${r.filter == '#' ? '' : '${r.filter} '}· '
                      '${r.messages} messages · '
                      '${PayloadCodec.formatBytes(r.bytes)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        Expanded(
          child: IndexedStack(
            index: _tab,
            children: [
              // Hidden tabs stop rebuilding on every incoming message.
              for (var i = 0; i < tabs.length; i++)
                TickerMode(enabled: i == _tab, child: tabs[i]),
            ],
          ),
        ),
      ],
    );
    return KeepScreenOn(
      enabled: context.select<AppSettings, bool>((s) => s.keepScreenOn),
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: ListenableBuilder(
            listenable: session,
            builder: (context, _) => _Title(session: session),
          ),
          actions: [
            ListenableBuilder(
              listenable: session,
              builder: (context, _) {
                final unseen = session.unseenAlerts;
                return IconButton(
                  tooltip: 'Alerts',
                  icon: Badge(
                    isLabelVisible: unseen > 0,
                    label: Text('$unseen'),
                    child: Icon(
                      session.alertRules.any((r) => r.enabled)
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none,
                    ),
                  ),
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => AlertsScreen(
                        session: session,
                        initialTab: unseen > 0 ? 1 : 0,
                      ),
                    ),
                  ),
                );
              },
            ),
            if (!session.isReplay)
              ListenableBuilder(
                listenable: session,
                builder: (context, _) => IconButton(
                  tooltip: session.isRecording
                      ? 'Stop recording'
                      : 'Record to file',
                  icon: Icon(
                    session.isRecording
                        ? Icons.stop_circle_outlined
                        : Icons.fiber_manual_record_outlined,
                    color: session.isRecording ? AppTheme.danger : null,
                  ),
                  onPressed: _toggleRecording,
                ),
              ),
            if (!session.isReplay)
              IconButton(
                tooltip: 'Subscriptions',
                icon: const Icon(Icons.filter_alt_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SubscriptionsScreen(session: session),
                  ),
                ),
              ),
            if (!session.isReplay)
              ListenableBuilder(
                listenable: session,
                builder: (context, _) =>
                    session.state == SessionState.disconnected
                    ? IconButton(
                        tooltip: 'Connect',
                        icon: const Icon(
                          Icons.power_settings_new,
                          color: AppTheme.success,
                        ),
                        onPressed: session.connect,
                      )
                    : IconButton(
                        tooltip: 'Disconnect',
                        icon: const Icon(
                          Icons.power_settings_new,
                          color: AppTheme.danger,
                        ),
                        onPressed: session.disconnect,
                      ),
              ),
            PopupMenuButton<String>(
              onSelected: _onMenu,
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'export_json',
                  child: Text(context.l10n.exportJson),
                ),
                PopupMenuItem(
                  value: 'export_csv',
                  child: Text(context.l10n.exportCsv),
                ),
                PopupMenuItem(
                  value: 'clear',
                  child: Text(context.l10n.clearAllData),
                ),
                PopupMenuItem(
                  value: 'devices',
                  child: Text(context.l10n.setUpDevices),
                ),
                PopupMenuItem(
                  value: 'table',
                  child: Text(context.l10n.tableView),
                ),
                PopupMenuItem(
                  value: 'snapshots',
                  child: Text(context.l10n.snapshots),
                ),
                PopupMenuItem(value: 'map', child: Text(context.l10n.mapView)),
                PopupMenuItem(
                  value: 'checks',
                  child: Text(context.l10n.payloadChecks),
                ),
                PopupMenuItem(
                  value: 'responders',
                  child: Text(context.l10n.autoResponders),
                ),
                PopupMenuItem(
                  value: 'quiet',
                  child: Text(context.l10n.quietTopics),
                ),
                PopupMenuItem(
                  value: 'compare',
                  child: Text(context.l10n.compareTopics),
                ),
                PopupMenuItem(
                  value: 'decoders',
                  child: Text(context.l10n.payloadDecoders),
                ),
                PopupMenuItem(
                  value: 'edit',
                  child: Text(context.l10n.editConnection),
                ),
              ],
            ),
          ],
        ),
        // Always a Row (rail only when wide) so the tabs' state survives
        // rotating or resizing across the tablet breakpoint.
        body: Row(
          children: [
            if (wide) ...[
              NavigationRail(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                labelType: NavigationRailLabelType.all,
                destinations: [
                  for (final (icon, selected, label) in _destinations(context))
                    NavigationRailDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: Text(label),
                    ),
                ],
              ),
              const VerticalDivider(width: 1),
            ],
            Expanded(
              child: KeyedSubtree(key: _contentKey, child: content),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: _tab,
                onDestinationSelected: (i) => setState(() => _tab = i),
                destinations: [
                  for (final (icon, selected, label) in _destinations(context))
                    NavigationDestination(
                      icon: Icon(icon),
                      selectedIcon: Icon(selected),
                      label: label,
                    ),
                ],
              ),
      ),
    );
  }

  static List<(IconData, IconData, String)> _destinations(
    BuildContext context,
  ) => [
    (Icons.account_tree_outlined, Icons.account_tree, context.l10n.tabTopics),
    (Icons.stream_outlined, Icons.stream, context.l10n.tabStream),
    (Icons.send_outlined, Icons.send, context.l10n.tabPublish),
    (Icons.dashboard_outlined, Icons.dashboard, context.l10n.tabDashboard),
    (Icons.insights_outlined, Icons.insights, context.l10n.tabStats),
  ];

  Future<void> _toggleRecording() async {
    if (session.isRecording) {
      final info = await session.stopRecording();
      if (mounted && info != null) {
        showSnack(context, 'Saved ${info.messages} messages to ${info.name}');
      }
      return;
    }
    final dir = context.read<SessionManager>().recordingsDir;
    if (dir == null) return;
    final filter = TextEditingController(text: '#');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => DisposeWith(
        controllers: [filter],
        child: AlertDialog(
          title: const Text('Record to file'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Every message received or published is written to a file on '
                'this device until you stop (max 200 MB). Open recordings from '
                'the connections screen.',
              ),
              const SizedBox(height: 12),
              TextField(
                controller: filter,
                decoration: const InputDecoration(
                  labelText: 'Only topics matching',
                ),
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
              child: const Text('Start'),
            ),
          ],
        ),
      ),
    );
    final f = filter.text.trim().isEmpty ? '#' : filter.text.trim();
    if (ok != true || !mounted) return;
    final err = TopicMatcher.validateFilter(f);
    if (err != null) {
      showSnack(context, err, error: true);
      return;
    }
    await session.startRecording(dir, filter: f);
  }

  Future<void> _onMenu(String v) async {
    switch (v) {
      case 'export_json':
      case 'export_csv':
        if (session.streamLength == 0) {
          showSnack(context, 'No messages to export');
          return;
        }
        await Exporter.share(
          session.stream.toList(),
          format: v == 'export_json' ? ExportFormat.json : ExportFormat.csv,
          name: session.profile.name,
        );
      case 'clear':
        final settings = context.read<AppSettings>();
        if (settings.confirmDestructive &&
            !await confirm(
              context,
              title: 'Clear all data?',
              message:
                  'Removes all topics, messages and statistics for this session. '
                  'Nothing is deleted on the broker.',
              confirmLabel: 'Clear',
              destructive: true,
            )) {
          return;
        }
        session.clearData();
      case 'devices':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DevicesScreen(session: session)),
        );
      case 'table':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => TableScreen(session: session)),
        );
      case 'snapshots':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => BaselinesScreen(session: session)),
        );
      case 'map':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => MapScreen(session: session)),
        );
      case 'checks':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChecksScreen(session: session)),
        );
      case 'responders':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => RespondersScreen(session: session)),
        );
      case 'quiet':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuietTopicsScreen(session: session),
          ),
        );
      case 'compare':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => CompareScreen(session: session)),
        );
      case 'decoders':
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => DecodersScreen(session: session)),
        );
      case 'edit':
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileEditorScreen(profile: session.profile),
          ),
        );
        if (mounted && session.isConnected) {
          showSnack(context, 'Reconnect to apply connection changes');
        }
    }
  }
}

class _Title extends StatelessWidget {
  const _Title({required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          session.profile.name,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Row(
          children: [
            StatusDot(state: session.state, size: 7),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                session.isConnected
                    ? session.profile.uri
                    : stateLabel(session.state),
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Shows errors and reconnect countdowns under the app bar.
class _ConnectionBanner extends StatefulWidget {
  const _ConnectionBanner({required this.session});
  final BrokerSession session;

  @override
  State<_ConnectionBanner> createState() => _ConnectionBannerState();
}

class _ConnectionBannerState extends State<_ConnectionBanner> {
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (widget.session.state == SessionState.reconnecting && mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.session;
    final theme = Theme.of(context);
    String? text;
    Color color = AppTheme.warning;
    Widget? action;

    if (s.state == SessionState.reconnecting) {
      final at = s.nextReconnectAt;
      final secs = at == null
          ? null
          : (at.difference(DateTime.now()).inMilliseconds / 1000).ceil();
      text = secs == null || secs <= 0
          ? 'Reconnecting…'
          : 'Connection lost. Retrying in ${secs}s';
      if (s.error != null) text = '$text · ${s.error}';
      action = TextButton(
        onPressed: s.reconnectNow,
        child: const Text('Retry now'),
      );
    } else if (s.state == SessionState.disconnected && s.error != null) {
      text = s.error;
      color = AppTheme.danger;
      action = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DiagnosticsScreen(profile: s.profile),
              ),
            ),
            child: const Text('Diagnose'),
          ),
          TextButton(onPressed: s.connect, child: const Text('Retry')),
        ],
      );
    } else if (s.isReplay) {
      text = 'Recording · ${s.streamLength} messages (offline)';
      color = AppTheme.outgoing;
    } else if (s.state == SessionState.disconnected) {
      text = 'Offline — showing data from the last session';
      color = theme.colorScheme.outline;
      action = TextButton(onPressed: s.connect, child: const Text('Connect'));
    }

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Container(
              width: double.infinity,
              color: color.withValues(alpha: 0.14),
              padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
              child: Row(
                children: [
                  Icon(Icons.info_outline, size: 16, color: color),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      text,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  ?action,
                ],
              ),
            ),
    );
  }
}

/// Human friendly session summary used in several tabs.
String sessionSummary(BrokerSession s) =>
    '${Fmt.compact(s.tree.topicCount)} topics · '
    '${Fmt.compact(s.stats.messagesIn)} received';
