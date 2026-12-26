import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'terms_screen.dart';
import '../widgets/payload_view.dart';
import 'publish_tab.dart';
import 'session_screen.dart';
import 'topic_detail_screen.dart';
import '../../l10n/l10n.dart';

/// Bottom sheet showing a single message in full.
Future<void> showMessageSheet(
  BuildContext context,
  BrokerSession session,
  MqttMessageRecord m, {
  bool showOpenTopic = true,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    builder: (ctx) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.7,
      maxChildSize: 0.95,
      minChildSize: 0.4,
      builder: (ctx, scroll) => MessageDetails(
        session: session,
        message: m,
        controller: scroll,
        showOpenTopic: showOpenTopic,
        // Actions from inside the sheet close it first.
        onNavigate: () => Navigator.pop(ctx),
        hostContext: context,
      ),
    ),
  );
}

/// Full view of one message (payload, metadata and actions). Used in the
/// bottom sheet on phones and as a side pane on tablets.
class MessageDetails extends StatelessWidget {
  const MessageDetails({
    super.key,
    required this.session,
    required this.message,
    this.controller,
    this.showOpenTopic = true,
    this.onNavigate,
    this.hostContext,
  });

  final BrokerSession session;
  final MqttMessageRecord message;
  final ScrollController? controller;
  final bool showOpenTopic;

  /// Called before navigating away (e.g. to close a sheet).
  final VoidCallback? onNavigate;

  /// Context to navigate from (the sheet's parent), defaults to [context].
  final BuildContext? hostContext;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final theme = Theme.of(context);
    final nav = hostContext ?? context;
    return ListView(
      controller: controller,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
      children: [
        Row(
          children: [
            Icon(
              m.outgoing ? Icons.north_east : Icons.south_west,
              size: 18,
              color: m.outgoing
                  ? context.colors.outgoing
                  : context.colors.success,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (session.displayName(m.topic) case final name?)
                    Text(name, style: Theme.of(context).textTheme.titleSmall),
                  SelectableText(
                    m.topic,
                    style: AppTheme.mono(
                      context,
                      size: 15,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          Fmt.dateTime(m.timestamp),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ActionChip(
              avatar: const Icon(Icons.copy, size: 16),
              label: Text(l10n.copyTopic),
              onPressed: () =>
                  copyToClipboard(context, m.topic, what: l10n.topicCopied),
            ),
            if (showOpenTopic && session.tree.find(m.topic) != null)
              ActionChip(
                avatar: const Icon(Icons.open_in_new, size: 16),
                label: Text(l10n.openTopic),
                onPressed: () {
                  onNavigate?.call();
                  Navigator.push(
                    nav,
                    MaterialPageRoute(
                      builder: (_) =>
                          TopicDetailScreen(session: session, topic: m.topic),
                    ),
                  );
                },
              ),
            if (session.canPublish &&
                !m.outgoing &&
                (m.responseTopic?.isNotEmpty ?? false))
              ActionChip(
                avatar: const Icon(Icons.reply, size: 16),
                label: Text(l10n.reply),
                onPressed: () {
                  onNavigate?.call();
                  showPublishSheet(nav, session, replyTo: m);
                },
              ),
            if (session.tree.find(m.topic) != null)
              ActionChip(
                avatar: const Icon(Icons.account_tree_outlined, size: 16),
                label: Text(l10n.showInTopics),
                onPressed: () {
                  onNavigate?.call();
                  session.view.showInTree(m.topic, WorkspaceTab.topics);
                  returnToWorkspace(nav, session);
                },
              ),
            if (session.canPublish)
              ActionChip(
                avatar: const Icon(Icons.edit_outlined, size: 16),
                label: Text(l10n.editAndPublish),
                onPressed: () {
                  onNavigate?.call();
                  showPublishSheet(nav, session, fromMessage: m);
                },
              ),
          ],
        ),
        const SizedBox(height: 16),
        PayloadView(key: ValueKey(m.id), message: m),
        const SizedBox(height: 16),
        SectionHeader(l10n.details, padding: const EdgeInsets.only(bottom: 6)),
        MessageMetaTable(message: m),
        const SizedBox(height: 8),
        const TermsLink(),
      ],
    );
  }
}
