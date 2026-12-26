import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/trouble.dart';
import '../../l10n/l10n.dart';
import '../../services/broker_session.dart';
import '../screens/topic_detail_screen.dart';
import '../theme.dart';
import 'common.dart';

/// What is wrong, in words: "Silent for 4 min, usually every 1 s".
String describeTrouble(Trouble t) {
  final since = Fmt.time(t.since, millis: false);
  return switch (t.kind) {
    TroubleKind.silent => l10n.troubleSilent(
      Fmt.shortDuration(DateTime.now().difference(t.since)),
      Fmt.interval(t.usual ?? Duration.zero),
    ),
    TroubleKind.brokenJson => l10n.troubleBrokenJson(since),
    TroubleKind.check => l10n.troubleCheck(t.detail ?? '', since),
  };
}

Color troubleColor(BuildContext context, TroubleKind k) =>
    k == TroubleKind.silent ? context.colors.warning : context.colors.danger;

/// Stands below the topics while some of them need attention.
class TroubleStrip extends StatelessWidget {
  const TroubleStrip({super.key, required this.session});
  final BrokerSession session;

  @override
  Widget build(BuildContext context) {
    final troubled = session.tree.troubled;
    if (troubled.isEmpty) return const SizedBox.shrink();
    final only = troubled.length == 1 ? troubled.first : null;
    return StatusStrip(
      icon: Icons.warning_amber_rounded,
      color: context.colors.warning,
      text: l10n.troubleTopics(troubled.length),
      action: TextButton(
        onPressed: () => only != null
            ? _open(context, only.path)
            : _showTrouble(context, session),
        child: Text(l10n.show),
      ),
    );
  }

  void _open(BuildContext context, String topic) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => TopicDetailScreen(session: session, topic: topic),
    ),
  );
}

void _showTrouble(BuildContext context, BrokerSession session) =>
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.8,
        ),
        child: ListenableBuilder(
          listenable: session,
          builder: (ctx, _) {
            final nodes = session.tree.troubled.toList()
              ..sort((a, b) => a.trouble!.since.compareTo(b.trouble!.since));
            return ListView.builder(
              shrinkWrap: true,
              itemCount: nodes.length,
              itemBuilder: (ctx, i) {
                final n = nodes[i];
                final t = n.trouble!;
                final name = session.displayName(n.path);
                return ListTile(
                  leading: Icon(
                    t.kind == TroubleKind.silent
                        ? Icons.timer_off_outlined
                        : Icons.error_outline,
                    color: troubleColor(ctx, t.kind),
                  ),
                  title: Text(
                    name ?? n.path,
                    style: name == null ? AppTheme.mono(ctx, size: 13.5) : null,
                  ),
                  subtitle: Text(describeTrouble(t)),
                  onTap: () {
                    final nav = Navigator.of(ctx)..pop();
                    nav.push(
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            TopicDetailScreen(session: session, topic: n.path),
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
