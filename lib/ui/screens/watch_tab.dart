import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'topic_detail_screen.dart';

/// Dashboard of pinned topics with their latest values and trends.
class WatchTab extends StatefulWidget {
  const WatchTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<WatchTab> createState() => _WatchTabState();
}

class _WatchTabState extends State<WatchTab> {
  Timer? _ticker;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    // Refresh "x seconds ago" labels.
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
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
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        final pins = session.profile.pinnedTopics;
        return Scaffold(
          backgroundColor: Colors.transparent,
          floatingActionButton: FloatingActionButton(
            tooltip: 'Watch a topic',
            onPressed: _add,
            child: const Icon(Icons.add),
          ),
          body: pins.isEmpty
              ? EmptyState(
                  icon: Icons.push_pin_outlined,
                  title: 'Watch list is empty',
                  message:
                      'Pin topics from the tree or topic details to '
                      'keep an eye on their latest values here.',
                  action: OutlinedButton.icon(
                    onPressed: _add,
                    icon: const Icon(Icons.add),
                    label: const Text('Add topic'),
                  ),
                )
              : ReorderableListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                  itemCount: pins.length,
                  onReorderItem: session.reorderPins,
                  itemBuilder: (context, i) => Padding(
                    key: ValueKey(pins[i]),
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _WatchCard(session: session, topic: pins[i]),
                  ),
                ),
        );
      },
    );
  }

  Future<void> _add() async {
    final topic = await showDialog<String>(
      context: context,
      builder: (ctx) => _TopicPicker(session: session),
    );
    if (topic != null && topic.isNotEmpty && !session.isPinned(topic)) {
      session.togglePin(topic);
    }
  }
}

class _WatchCard extends StatelessWidget {
  const _WatchCard({required this.session, required this.topic});
  final BrokerSession session;
  final String topic;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final node = session.tree.find(topic);
    final m = node?.last;
    final now = DateTime.now();

    final series = <double>[];
    String? numericKey;
    if (node != null) {
      for (final h in node.history) {
        final f = PayloadCodec.numericFields(h.decoded);
        if (f.isEmpty) continue;
        numericKey ??= f.containsKey('') ? '' : f.keys.first;
        final v = f[numericKey];
        if (v != null) series.add(v);
      }
    }
    final isNumber =
        m != null &&
        PayloadCodec.numericFields(m.decoded).containsKey('') &&
        (m.decoded.text?.length ?? 99) < 24;
    final stale = m != null && now.difference(m.timestamp).inMinutes >= 5;

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TopicDetailScreen(session: session, topic: topic),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      topic.split('/').last,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      topic,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.mono(
                        context,
                        size: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 8),
                    if (m == null)
                      Text(
                        'No value received yet',
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontStyle: FontStyle.italic,
                          color: theme.colorScheme.outline,
                        ),
                      )
                    else if (isNumber)
                      Text(
                        m.decoded.text!.trim(),
                        style: theme.textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: stale ? theme.colorScheme.outline : null,
                        ),
                      )
                    else if (_fields(m.decoded.json) case final f?)
                      Wrap(
                        spacing: 16,
                        runSpacing: 6,
                        children: [
                          for (final e in f.entries)
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  e.key,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                                Text(
                                  e.value,
                                  style: theme.textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      )
                    else
                      Text(
                        m.decoded.isEmpty
                            ? '(empty)'
                            : PayloadCodec.preview(
                                m.decoded,
                                m.payload,
                                maxLength: 200,
                              ),
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: AppTheme.mono(context, size: 13),
                      ),
                    if (series.length >= 2) ...[
                      const SizedBox(height: 8),
                      Sparkline(
                        values: series.length > 60
                            ? series.sublist(series.length - 60)
                            : series,
                        height: 32,
                      ),
                      if (numericKey != null && numericKey.isNotEmpty)
                        Text(
                          numericKey,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.outline,
                          ),
                        ),
                    ],
                    if (m != null) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.schedule,
                            size: 12,
                            color: stale
                                ? AppTheme.warning
                                : theme.colorScheme.outline,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            Fmt.ago(m.timestamp, now),
                            style: theme.textTheme.labelSmall,
                          ),
                          const SizedBox(width: 8),
                          if (m.retain) const RetainTag(),
                          if (m.restored) ...[
                            const SizedBox(width: 4),
                            const Tag('last session', icon: Icons.history),
                          ],
                          const SizedBox(width: 4),
                          Text(
                            '${node!.messageCount} msgs',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Unpin',
                icon: const Icon(Icons.push_pin, size: 20),
                onPressed: () => session.togglePin(topic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Top-level scalar fields of a small JSON object, for a compact display.
Map<String, String>? _fields(Object? json) {
  if (json is! Map || json.isEmpty || json.length > 8) return null;
  final out = <String, String>{};
  for (final e in json.entries) {
    final v = e.value;
    if (v is Map || v is List) return null;
    out['${e.key}'] = v is double ? Fmt.number(v) : '$v';
  }
  return out;
}

class _TopicPicker extends StatefulWidget {
  const _TopicPicker({required this.session});
  final BrokerSession session;

  @override
  State<_TopicPicker> createState() => _TopicPickerState();
}

class _TopicPickerState extends State<_TopicPicker> {
  final _c = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _submit(String t) {
    final err = TopicMatcher.validateTopic(t.trim());
    if (err != null) {
      setState(() => _error = err);
      return;
    }
    Navigator.pop(context, t.trim());
  }

  @override
  Widget build(BuildContext context) {
    final q = _c.text.trim().toLowerCase();
    final options = widget.session.tree.allTopicNames
        .where((t) => q.isEmpty || t.toLowerCase().contains(q))
        .where((t) => !widget.session.isPinned(t))
        .take(50)
        .toList();
    return AlertDialog(
      title: const Text('Watch topic'),
      contentPadding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      content: SizedBox(
        width: 480,
        height: 360,
        child: Column(
          children: [
            TextField(
              controller: _c,
              autofocus: true,
              autocorrect: false,
              style: AppTheme.mono(context, size: 14),
              decoration: InputDecoration(
                hintText: 'Search or type a topic',
                prefixIcon: const Icon(Icons.search),
                errorText: _error,
              ),
              onChanged: (_) => setState(() => _error = null),
              onSubmitted: _submit,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: ListView(
                children: [
                  for (final o in options)
                    ListTile(
                      dense: true,
                      title: Text(o, style: AppTheme.mono(context, size: 13)),
                      onTap: () => Navigator.pop(context, o),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => _submit(_c.text),
          child: const Text('Add'),
        ),
      ],
    );
  }
}
