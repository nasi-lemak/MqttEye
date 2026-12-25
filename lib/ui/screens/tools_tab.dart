import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../l10n/l10n.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'alerts_screen.dart';
import 'baselines_screen.dart';
import 'checks_screen.dart';
import 'compare_screen.dart';
import 'decoders_screen.dart';
import 'devices_screen.dart';
import 'diagnostics_screen.dart';
import 'map_screen.dart';
import 'quiet_topics_screen.dart';
import 'recordings_screen.dart';
import 'responders_screen.dart';
import 'sequences_screen.dart';
import 'session_screen.dart';
import 'stats_tab.dart';
import 'subscriptions_screen.dart';
import 'table_screen.dart';

/// Everything a workspace can do beyond browsing, publishing and dashboards,
/// grouped by what one is trying to achieve.
class ToolsTab extends StatelessWidget {
  const ToolsTab({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        final l = context.l10n;
        final s = session;
        final live = !s.isReplay;
        final enabledAlerts = s.alertRules.where((r) => r.enabled).length;
        final failing = s.checkFailures.length;
        final refused = s.refusedSubscriptions.length;
        final responders = s.responders.where((r) => r.enabled).length;
        String count(int n, String hint, String noun) =>
            n == 0 ? hint : '$n $noun${n == 1 ? '' : 's'}';

        final groups = <(String, List<_Tool>)>[
          (
            l.toolsInvestigate,
            [
              _Tool(
                Icons.insights,
                l.statistics,
                l.statisticsHint,
                (_) => StatsScreen(session: s),
              ),
              _Tool(
                Icons.sensors_off_outlined,
                l.quietTopics,
                l.quietTopicsHint,
                (_) => QuietTopicsScreen(session: s),
              ),
              _Tool(
                Icons.difference_outlined,
                l.snapshots,
                l.snapshotsHint,
                (_) => BaselinesScreen(session: s),
              ),
              _Tool(
                Icons.stacked_line_chart,
                l.compareTopics,
                l.compareTopicsHint,
                (_) => CompareScreen(session: s),
              ),
              _Tool(
                Icons.table_chart_outlined,
                l.tableView,
                l.tableViewHint,
                (_) => TableScreen(session: s),
              ),
              _Tool(
                Icons.map_outlined,
                l.mapView,
                l.mapViewHint,
                (_) => MapScreen(session: s),
              ),
              if (live && !s.profile.isDemo)
                _Tool(
                  Icons.network_check,
                  l.checkConnection,
                  l.checkConnectionHint,
                  (_) => DiagnosticsScreen(profile: s.profile),
                ),
            ],
          ),
          (
            l.toolsWatch,
            [
              _Tool(
                Icons.notifications_none,
                l.alerts,
                s.unseenAlerts > 0
                    ? '${s.unseenAlerts} new'
                    : count(enabledAlerts, l.alertsHint, 'active rule'),
                (_) => AlertsScreen(
                  session: s,
                  initialTab: s.unseenAlerts > 0 ? 1 : 0,
                ),
                attention: s.unseenAlerts > 0,
              ),
              _Tool(
                Icons.rule,
                l.payloadChecks,
                failing > 0
                    ? '$failing topic${failing == 1 ? '' : 's'} failing'
                    : count(s.checks.length, l.payloadChecksHint, 'check'),
                (_) => ChecksScreen(session: s),
                attention: failing > 0,
              ),
            ],
          ),
          (
            l.toolsRecord,
            [
              if (live)
                _Tool.action(
                  s.isRecording
                      ? Icons.stop_circle_outlined
                      : Icons.fiber_manual_record_outlined,
                  s.isRecording ? l.stopRecording : l.startRecording,
                  s.isRecording
                      ? '${s.recording!.messages} messages, '
                            '${PayloadCodec.formatBytes(s.recording!.bytes)}'
                      : l.recordingHint,
                  (c) => toggleRecording(c, s),
                ),
              if (live)
                _Tool(
                  Icons.folder_open,
                  l.recordings,
                  l.recordingsHint,
                  (_) => const RecordingsScreen(),
                ),
              _Tool.action(
                Icons.ios_share,
                l.exportMessages,
                s.streamLength == 0
                    ? l.exportMessagesHint
                    : '${Fmt.compact(s.streamLength)} messages, JSON or CSV',
                (c) => exportStream(c, s),
              ),
            ],
          ),
          if (live)
            (
              l.toolsSimulate,
              [
                _Tool(
                  Icons.playlist_play,
                  l.sequences,
                  s.runningSequence != null
                      ? 'Running "${s.runningSequence!.name}"'
                      : count(s.sequences.length, l.sequencesHint, 'sequence'),
                  (_) => SequencesScreen(session: s),
                ),
                _Tool(
                  Icons.quickreply_outlined,
                  l.autoResponders,
                  s.respondersPaused && responders > 0
                      ? 'Paused, $responders ready'
                      : count(responders, l.autoRespondersHint, 'active'),
                  (_) => RespondersScreen(session: s),
                ),
              ],
            ),
          (
            l.toolsConfigure,
            [
              if (live)
                _Tool(
                  Icons.filter_alt_outlined,
                  l.subscriptions,
                  refused > 0
                      ? '$refused refused by the broker'
                      : l.subscriptionsHint,
                  (_) => SubscriptionsScreen(session: s),
                  attention: refused > 0,
                ),
              _Tool(
                Icons.data_object,
                l.payloadDecoders,
                count(s.decoders.length, l.payloadDecodersHint, 'decoder'),
                (_) => DecodersScreen(session: s),
              ),
              if (live)
                _Tool(
                  Icons.home_outlined,
                  l.setUpDevices,
                  l.setUpDevicesHint,
                  (_) => DevicesScreen(session: s),
                ),
            ],
          ),
        ];

        return LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 1000
                ? 3
                : box.maxWidth >= 640
                ? 2
                : 1;
            // Fill columns in reading order, keeping them about equally long.
            final cols = List.generate(columns, (_) => <Widget>[]);
            final heights = List.filled(columns, 0);
            for (final (title, tools) in groups) {
              var i = 0;
              for (var c = 1; c < columns; c++) {
                if (heights[c] < heights[i]) i = c;
              }
              heights[i] += tools.length + 1;
              cols[i].add(SectionHeader(title));
              cols[i].addAll([for (final t in tools) _ToolRow(tool: t)]);
            }
            return SingleChildScrollView(
              padding: const EdgeInsets.only(bottom: 24),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final c in cols)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: c,
                      ),
                    ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _Tool {
  _Tool(
    this.icon,
    this.title,
    this.subtitle,
    WidgetBuilder screen, {
    this.attention = false,
  }) : opens = true,
       run = ((context) =>
           Navigator.push(context, MaterialPageRoute<void>(builder: screen)));

  _Tool.action(this.icon, this.title, this.subtitle, this.run)
    : attention = false,
      opens = false;

  final IconData icon;
  final String title;
  final String subtitle;
  final bool attention;
  final bool opens;
  final void Function(BuildContext context) run;
}

class _ToolRow extends StatelessWidget {
  const _ToolRow({required this.tool});
  final _Tool tool;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(tool.icon, color: theme.colorScheme.onSurfaceVariant),
      title: Text(tool.title),
      subtitle: Text(
        tool.subtitle,
        style: theme.textTheme.bodySmall?.copyWith(
          color: tool.attention
              ? context.colors.danger
              : theme.colorScheme.onSurfaceVariant,
          fontWeight: tool.attention ? FontWeight.w600 : null,
        ),
      ),
      trailing: tool.opens
          ? Icon(
              Icons.chevron_right,
              size: 20,
              color: theme.colorScheme.outline,
            )
          : null,
      onTap: () => tool.run(context),
    );
  }
}

/// Statistics as a screen of its own.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.l10n.statistics)),
    body: StatsTab(session: session),
  );
}

/// Shares the messages in the stream as a file.
Future<void> exportStream(BuildContext context, BrokerSession session) async {
  if (session.streamLength == 0) {
    showSnack(context, 'No messages to export');
    return;
  }
  final format = await showModalBottomSheet<ExportFormat>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'The file contains topics and full payloads'
              '${session.streamDropped > 0 ? '. ${Fmt.compact(session.streamDropped)} older messages are no longer in memory and are not included' : ''}.',
              style: Theme.of(ctx).textTheme.bodyMedium,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.data_object),
            title: const Text('JSON'),
            subtitle: const Text('Everything, including MQTT 5 properties'),
            onTap: () => Navigator.pop(ctx, ExportFormat.json),
          ),
          ListTile(
            leading: const Icon(Icons.table_rows_outlined),
            title: const Text('CSV'),
            subtitle: const Text('For spreadsheets'),
            onTap: () => Navigator.pop(ctx, ExportFormat.csv),
          ),
        ],
      ),
    ),
  );
  if (format == null) return;
  await Exporter.share(
    session.stream.toList(),
    format: format,
    name: session.profile.name,
  );
}
