import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/payload_view.dart';
import 'publish_tab.dart';
import 'topic_detail_screen.dart';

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
      builder: (ctx, scroll) {
        final theme = Theme.of(ctx);
        return ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            Row(
              children: [
                Icon(
                  m.outgoing ? Icons.north_east : Icons.south_west,
                  size: 18,
                  color: m.outgoing ? AppTheme.outgoing : AppTheme.success,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: SelectableText(
                    m.topic,
                    style: AppTheme.mono(
                      ctx,
                      size: 15,
                    ).copyWith(fontWeight: FontWeight.w600),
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
                  label: const Text('Topic'),
                  onPressed: () =>
                      copyToClipboard(ctx, m.topic, what: 'Topic copied'),
                ),
                if (showOpenTopic && session.tree.find(m.topic) != null)
                  ActionChip(
                    avatar: const Icon(Icons.open_in_new, size: 16),
                    label: const Text('Open topic'),
                    onPressed: () {
                      Navigator.pop(ctx);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => TopicDetailScreen(
                            session: session,
                            topic: m.topic,
                          ),
                        ),
                      );
                    },
                  ),
                ActionChip(
                  avatar: const Icon(Icons.replay, size: 16),
                  label: const Text('Republish'),
                  onPressed: () {
                    Navigator.pop(ctx);
                    showPublishSheet(context, session, fromMessage: m);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            PayloadView(message: m),
            const SizedBox(height: 16),
            const SectionHeader('Details', padding: EdgeInsets.only(bottom: 6)),
            MessageMetaTable(message: m),
          ],
        );
      },
    ),
  );
}
