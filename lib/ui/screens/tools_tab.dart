import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/trouble.dart';
import '../../l10n/l10n.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../../services/exporter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'alerts_screen.dart';
import 'baselines_screen.dart';
import 'export_screen.dart';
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
        String? count(int n, String Function(num) text) =>
            n == 0 ? null : text(n);

        final groups = <(String, List<_Tool>)>[
          (
            l.toolsFindProblem,
            [
              if (live && !s.profile.isDemo)
                _Tool(
                  Icons.network_check,
                  l.checkConnection,
                  l.checkConnectionHint,
                  (_) => DiagnosticsScreen(profile: s.profile),
                ),
              _Tool(
                Icons.sensors_off_outlined,
                l.quietTopics,
                l.quietTopicsHint,
                (_) => QuietTopicsScreen(session: s),
                status: count(
                  s.tree.troubled
                      .where((n) => n.trouble?.kind == TroubleKind.silent)
                      .length,
                  (n) => '$n',
                ),
                attention: true,
              ),
              _Tool(
                Icons.rule,
                l.payloadChecks,
                l.payloadChecksHint,
                (_) => ChecksScreen(session: s),
                status: failing > 0
                    ? l10n.topicTopicsFailing(failing)
                    : count(s.checks.length, l.checkCount),
                attention: failing > 0,
              ),
              _Tool(
                Icons.difference_outlined,
                l.snapshots,
                l.snapshotsHint,
                (_) => BaselinesScreen(session: s),
              ),
              _Tool(
                Icons.insights,
                l.statistics,
                l.statisticsHint,
                (_) => StatsScreen(session: s),
              ),
            ],
          ),
          (
            l.toolsLookAtData,
            [
              _Tool(
                Icons.table_chart_outlined,
                l.tableView,
                l.tableViewHint,
                (_) => TableScreen(
                  session: s,
                  filter: s.tree.topicCount <= 200 ? '#' : '',
                ),
              ),
              _Tool(
                Icons.stacked_line_chart,
                l.compareTopics,
                l.compareTopicsHint,
                (_) => CompareScreen(session: s),
              ),
              _Tool(
                Icons.map_outlined,
                l.mapView,
                l.mapViewHint,
                (_) => MapScreen(session: s),
              ),
            ],
          ),
          (
            l.toolsWatchRecord,
            [
              _Tool(
                Icons.notifications_none,
                l.alerts,
                l.alertsHint,
                (_) => AlertsScreen(
                  session: s,
                  initialTab: s.unseenAlerts > 0 ? 1 : 0,
                ),
                status: s.unseenAlerts > 0
                    ? l10n.newLabel4(s.unseenAlerts)
                    : count(enabledAlerts, l.activeRules),
                attention: s.unseenAlerts > 0,
              ),
              if (live)
                _Tool.action(
                  s.isRecording
                      ? Icons.stop_circle_outlined
                      : Icons.fiber_manual_record_outlined,
                  s.isRecording ? l.stopRecording : l.startRecording,
                  l.recordingHint,
                  (c) => toggleRecording(c, s),
                  status: s.isRecording
                      ? l10n.messageMessages2(
                          s.recording!.messages,
                          PayloadCodec.formatBytes(s.recording!.bytes),
                        )
                      : null,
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
                l.exportMessagesHint,
                (c) => exportStream(c, s),
                status: s.streamLength == 0
                    ? null
                    : l10n.messageMessages(
                        Fmt.compact(s.streamLength),
                        s.streamLength,
                      ),
              ),
            ],
          ),
          if (live)
            (
              l.toolsAutomate,
              [
                _Tool(
                  Icons.playlist_play,
                  l.sequences,
                  l.sequencesHint,
                  (_) => SequencesScreen(session: s),
                  status: s.runningSequence != null
                      ? l10n.running(s.runningSequence!.name)
                      : count(s.sequences.length, l.sequenceCount),
                ),
                _Tool(
                  Icons.quickreply_outlined,
                  l.autoResponders,
                  l.autoRespondersHint,
                  (_) => RespondersScreen(session: s),
                  status: s.respondersPaused && responders > 0
                      ? l10n.pausedReady(responders)
                      : count(responders, l.activeCount),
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
                  l.subscriptionsHint,
                  (_) => SubscriptionsScreen(session: s),
                  status: refused > 0 ? l10n.refusedByTheBroker(refused) : null,
                  attention: refused > 0,
                ),
              _Tool(
                Icons.data_object,
                l.payloadDecoders,
                l.payloadDecodersHint,
                (_) => DecodersScreen(session: s),
                status: count(s.decoders.length, l.decoderCount),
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
    this.hint,
    WidgetBuilder screen, {
    this.status,
    this.attention = false,
  }) : opens = true,
       run = ((context) =>
           Navigator.push(context, MaterialPageRoute<void>(builder: screen)));

  _Tool.action(this.icon, this.title, this.hint, this.run, {this.status})
    : attention = false,
      opens = false;

  final IconData icon;
  final String title;

  /// What it is for.
  final String hint;

  /// What it is doing now, if anything.
  final String? status;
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
    final scheme = theme.colorScheme;
    final compact = context.select<AppSettings, bool>((s) => s.compact);
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () => tool.run(context),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: compact ? 44 : 56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 12, 6),
            child: Row(
              children: [
                Icon(tool.icon, size: 22, color: scheme.onSurfaceVariant),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(tool.title, style: theme.textTheme.bodyLarge),
                      if (!compact)
                        Text(
                          tool.hint,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
                if (tool.status case final status?) ...[
                  const SizedBox(width: 12),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 132),
                    child: Text(
                      status,
                      textAlign: TextAlign.end,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tool.attention
                            ? context.colors.danger
                            : scheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                const SizedBox(width: 6),
                if (tool.opens)
                  Icon(Icons.chevron_right, size: 20, color: scheme.outline)
                else
                  const SizedBox(width: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Statistics as a screen of its own.
class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: BrokerPageTitle(context.l10n.statistics, session: session),
    ),
    body: StatsTab(session: session),
  );
}

/// Shares the messages in the stream as a file.
Future<void> exportStream(BuildContext context, BrokerSession session) async {
  if (session.streamLength == 0) {
    showSnack(context, l10n.noMessagesToExport);
    return;
  }
  await Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => ExportScreen(
        source: ExportSource.messages(
          session.stream.toList(),
          name: session.profile.name,
        ),
        formats: const [ExportFormat.json, ExportFormat.csv],
        note: session.streamDropped > 0
            ? l10n.olderMessagesAreNoLongerIn(
                Fmt.compact(session.streamDropped),
              )
            : null,
      ),
    ),
  );
}
