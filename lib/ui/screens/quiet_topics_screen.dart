import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/quiet_topics.dart';
import '../../services/app_settings.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'topic_detail_screen.dart';
import '../../l10n/l10n.dart';

enum _QuietFilter {
  overdue,
  fiveMinutes,
  hour,
  all;

  String get label => switch (this) {
    overdue => l10n.overdue,
    fiveMinutes => l10n.quietMin,
    hour => l10n.quietH,
    all => l10n.all,
  };
}

/// Topics sorted by how long they have been silent, to spot devices that
/// went offline.
class QuietTopicsScreen extends StatefulWidget {
  const QuietTopicsScreen({super.key, required this.session});
  final BrokerSession session;

  @override
  State<QuietTopicsScreen> createState() => _QuietTopicsScreenState();
}

class _QuietTopicsScreenState extends State<QuietTopicsScreen> {
  _QuietFilter _filter = _QuietFilter.overdue;
  bool _includeStatic = false;
  Timer? _tick;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    // Silence grows with time even when no messages arrive.
    _tick = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  bool _keep(QuietTopic q) {
    if (!_includeStatic && q.isStatic) return false;
    return switch (_filter) {
      _QuietFilter.overdue => q.isOverdue || q.notSeenThisSession,
      _QuietFilter.fiveMinutes => q.silentFor >= const Duration(minutes: 5),
      _QuietFilter.hour => q.silentFor >= const Duration(hours: 1),
      _QuietFilter.all => true,
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showSys = context.watch<AppSettings>().showSysTopics;
    return Scaffold(
      appBar: AppBar(
        title: BrokerPageTitle(l10n.quietTopics, session: session),
      ),
      body: ListenableBuilder(
        listenable: session,
        builder: (context, _) {
          final all = QuietTopics.find(
            session.tree,
            observed: (n) => session.observedSilence(n.path, n.last?.timestamp),
          );
          final items = [
            for (final q in all)
              if ((showSys || !q.node.path.startsWith(r'$')) && _keep(q)) q,
          ];
          return CenteredList(
            padding: const EdgeInsets.only(bottom: 24),
            children: [
              if (!session.isConnected && !session.isReplay)
                StatusStrip(
                  icon: Icons.cloud_off,
                  color: context.colors.warning,
                  text: l10n.notSelectSinceNothingCanArrive(
                    session.offlineSince == null
                        ? 'none'
                        : Fmt.time(session.offlineSince!, millis: false),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  _filter == _QuietFilter.overdue
                      ? l10n.topicsSilentForMoreThanTheir(
                          QuietTopics.overdueFactor,
                        )
                      : l10n.longestSilentFirst,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final f in _QuietFilter.values)
                      ChoiceChip(
                        label: Text(f.label),
                        selected: _filter == f,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => _filter = f),
                      ),
                    FilterChip(
                      label: Text(l10n.staticRetained),
                      tooltip: l10n.includeRetainedTopicsThatWereOnly,
                      selected: _includeStatic,
                      onSelected: (v) => setState(() => _includeStatic = v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              if (items.isEmpty)
                SizedBox(
                  height: 320,
                  child: EmptyState(
                    icon:
                        _filter == _QuietFilter.overdue &&
                            all.any((q) => q.isLate)
                        ? Icons.hourglass_empty
                        : Icons.check_circle_outline,
                    title: all.isEmpty
                        ? l10n.noTopicsYet
                        : _filter == _QuietFilter.overdue
                        ? l10n.nothingOverdue
                        : l10n.noTopicsThisQuiet,
                    message:
                        _filter == _QuietFilter.overdue &&
                            all.isNotEmpty &&
                            session.isConnected
                        ? switch (all.where((q) => q.isLate).length) {
                            0 => l10n.everyTopicWithARegularRhythm,
                            final n => l10n.quietWatching(n),
                          }
                        : null,
                  ),
                )
              else
                for (final q in items) _QuietTile(session: session, item: q),
            ],
          );
        },
      ),
    );
  }
}

class _QuietTile extends StatelessWidget {
  const _QuietTile({required this.session, required this.item});
  final BrokerSession session;
  final QuietTopic item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final topic = item.node.path;
    final name = session.displayName(topic);
    final color = item.isOverdue || item.notSeenThisSession
        ? context.colors.warning
        : theme.colorScheme.onSurfaceVariant;
    final usual = item.usualInterval;
    return ListTile(
      leading: Icon(
        item.notSeenThisSession
            ? Icons.history_toggle_off
            : item.isOverdue
            ? Icons.notifications_paused_outlined
            : Icons.schedule,
        color: color,
      ),
      title: Text(
        name ?? topic,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: name == null ? AppTheme.mono(context, size: 13.5) : null,
      ),
      subtitle: Text(
        [
          if (name != null) topic,
          if (item.notSeenThisSession)
            l10n.notSeenSinceTheLastSession
          else if (usual != null)
            l10n.usuallyEvery(Fmt.interval(usual))
          else if (item.isStatic)
            l10n.retainedSentOnce
          else
            l10n.notEnoughMessagesToKnowIts,
        ].join(' · '),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall,
      ),
      trailing: Text(
        Fmt.shortDuration(item.silentFor),
        style: theme.textTheme.labelLarge?.copyWith(color: color),
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => TopicDetailScreen(session: session, topic: topic),
        ),
      ),
    );
  }
}
