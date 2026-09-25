import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'message_sheet.dart';

/// Chronological live log of every message, with filtering and pause.
class StreamTab extends StatefulWidget {
  const StreamTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<StreamTab> createState() => _StreamTabState();
}

class _StreamTabState extends State<StreamTab>
    with AutomaticKeepAliveClientMixin {
  final _filter = TextEditingController();
  String _query = '';
  bool _searchPayload = false;
  bool _showIn = true;
  bool _showOut = true;
  bool _retainedOnly = false;

  /// Snapshot shown while paused.
  List<MqttMessageRecord>? _frozen;
  int _frozenAtSeq = 0;

  BrokerSession get session => widget.session;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _filter.dispose();
    super.dispose();
  }

  bool _matches(MqttMessageRecord m) {
    if (m.outgoing ? !_showOut : !_showIn) return false;
    if (_retainedOnly && !m.retain) return false;
    final q = _query.trim();
    if (q.isEmpty) return true;
    if (TopicMatcher.isWildcard(q) && TopicMatcher.validateFilter(q) == null) {
      return TopicMatcher.matches(q, m.topic);
    }
    final lq = q.toLowerCase();
    if (m.topic.toLowerCase().contains(lq)) return true;
    final name = widget.session.displayName(m.topic);
    if (name != null && name.toLowerCase().contains(lq)) return true;
    if (_searchPayload) {
      final t = m.decoded.text;
      return t != null && t.toLowerCase().contains(lq);
    }
    return false;
  }

  void _togglePause() {
    setState(() {
      if (_frozen == null) {
        _frozen = session.stream.toList();
        _frozenAtSeq = _frozen!.isEmpty ? 0 : _frozen!.last.id;
      } else {
        _frozen = null;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        final source = _frozen ?? session.stream.toList();
        final items = source.reversed.where(_matches).toList();
        final newWhilePaused = _frozen == null
            ? 0
            : session.stream.where((m) => m.id > _frozenAtSeq).length;
        final wide = isWide(context);
        final list = Column(
          children: [
            _toolbar(context, items.length, source.length),
            if (_frozen != null)
              MaterialBanner(
                padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                content: Text(
                  newWhilePaused == 0
                      ? 'Paused'
                      : 'Paused · $newWhilePaused new message(s)',
                ),
                leading: const Icon(Icons.pause_circle_outline),
                actions: [
                  TextButton(
                    onPressed: _togglePause,
                    child: const Text('Resume'),
                  ),
                ],
              ),
            Expanded(
              child: items.isEmpty
                  ? EmptyState(
                      icon: Icons.stream,
                      title: source.isEmpty
                          ? 'No messages yet'
                          : 'No messages match the filter',
                      message: source.isEmpty
                          ? 'Messages appear here in real time as they arrive.'
                          : null,
                    )
                  : Scrollbar(
                      child: ListView.builder(
                        itemCount: items.length,
                        padding: const EdgeInsets.only(bottom: 24),
                        itemBuilder: (context, i) => _StreamItem(
                          key: ValueKey(items[i].id),
                          message: items[i],
                          label: session.label(items[i].topic),
                          selected: wide && _selected?.id == items[i].id,
                          onTap: () => wide
                              ? setState(() => _selected = items[i])
                              : showMessageSheet(context, session, items[i]),
                        ),
                      ),
                    ),
            ),
          ],
        );
        if (!wide) return list;
        // Tablet: stream and message details side by side.
        return Row(
          children: [
            Expanded(flex: 5, child: list),
            const VerticalDivider(width: 1),
            Expanded(
              flex: 6,
              child: _selected == null
                  ? const DetailPlaceholder(
                      icon: Icons.touch_app_outlined,
                      text: 'Select a message to inspect it',
                    )
                  : Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: MessageDetails(
                        key: ValueKey(_selected!.id),
                        session: session,
                        message: _selected!,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  /// Message shown in the detail pane on tablets.
  MqttMessageRecord? _selected;

  Widget _toolbar(BuildContext context, int shown, int total) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: TextField(
                    controller: _filter,
                    autocorrect: false,
                    decoration: InputDecoration(
                      hintText: 'Filter: text or wildcard (a/+/c, x/#)',
                      prefixIcon: const Icon(Icons.filter_list, size: 20),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _filter.clear();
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
              IconButton(
                tooltip: _frozen == null ? 'Pause' : 'Resume',
                icon: Icon(_frozen == null ? Icons.pause : Icons.play_arrow),
                onPressed: _togglePause,
              ),
              IconButton(
                tooltip: 'Clear stream',
                icon: const Icon(Icons.delete_sweep_outlined),
                onPressed: () {
                  session.clearStream();
                  if (_frozen != null) setState(() => _frozen = []);
                },
              ),
            ],
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip('Received', _showIn, (v) => _showIn = v),
                _chip('Published', _showOut, (v) => _showOut = v),
                _chip('Retained only', _retainedOnly, (v) => _retainedOnly = v),
                _chip(
                  'Search payloads',
                  _searchPayload,
                  (v) => _searchPayload = v,
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      shown == total
                          ? '${Fmt.compact(total)} msgs'
                          : '${Fmt.compact(shown)} / ${Fmt.compact(total)}',
                      style: theme.textTheme.labelSmall,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, bool value, void Function(bool) set) => Padding(
    padding: const EdgeInsets.only(right: 6),
    child: FilterChip(
      label: Text(label),
      showCheckmark: false,
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      selected: value,
      onSelected: (v) => setState(() => set(v)),
    ),
  );
}

class _StreamItem extends StatelessWidget {
  const _StreamItem({
    super.key,
    required this.message,
    required this.label,
    required this.onTap,
    this.selected = false,
  });
  final MqttMessageRecord message;

  /// Friendly name or topic.
  final String label;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final theme = Theme.of(context);
    final accent = m.outgoing
        ? AppTheme.outgoing
        : topicColor(m.topic, theme.brightness);
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? theme.colorScheme.primaryContainer.withValues(alpha: 0.5)
              : null,
          border: Border(
            left: BorderSide(color: accent, width: 3),
            bottom: BorderSide(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
              width: 0.5,
            ),
          ),
        ),
        padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  m.outgoing ? Icons.north_east : Icons.south_west,
                  size: 13,
                  color: m.outgoing ? AppTheme.outgoing : AppTheme.success,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.mono(
                      context,
                      size: 12.5,
                      color: accent,
                    ).copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 6),
                if (m.retain) ...[const RetainTag(), const SizedBox(width: 4)],
                if (m.qos > 0) ...[QosTag(m.qos), const SizedBox(width: 4)],
                Text(
                  Fmt.time(m.timestamp),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              m.decoded.isEmpty
                  ? '(empty)'
                  : PayloadCodec.preview(m.decoded, m.payload, maxLength: 240),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTheme.mono(
                context,
                size: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
