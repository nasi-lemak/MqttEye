import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/session_view.dart';
import '../../services/app_settings.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/payload_line.dart';
import '../widgets/publish_safety.dart';
import 'message_sheet.dart';
import '../../l10n/l10n.dart';

/// Chronological live log of every message, newest first.
///
/// Scrolling down holds the list still so a message can be read while others
/// keep arriving; the button at the top jumps back to the newest.
class StreamTab extends StatefulWidget {
  const StreamTab({super.key, required this.session});
  final BrokerSession session;

  @override
  State<StreamTab> createState() => _StreamTabState();
}

class _StreamTabState extends State<StreamTab> {
  late final _filter = TextEditingController(text: _view.streamQuery);
  final _scroll = ScrollController();

  /// Matching messages, oldest first. Extended as messages arrive instead of
  /// filtering the whole buffer every time.
  final List<MqttMessageRecord> _items = [];
  int _start = 0;

  /// Newest message looked at so far.
  int _lastId = -1;
  bool _reset = true;

  /// True while scrolled away from the newest message.
  bool _held = false;
  int _newWhileHeld = 0;
  int _heldId = -1;

  /// Message shown in the detail pane on tablets.
  MqttMessageRecord? _selected;

  BrokerSession get session => widget.session;
  SessionView get _view => widget.session.view;

  @override
  void initState() {
    super.initState();
    _view.addListener(_viewChanged);
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _view.removeListener(_viewChanged);
    _filter.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _viewChanged() {
    if (!mounted) return;
    if (_filter.text != _view.streamQuery) _filter.text = _view.streamQuery;
    _refilter();
  }

  void _refilter() => setState(() {
    _reset = true;
    _held = false;
    if (_scroll.hasClients) _scroll.jumpTo(0);
  });

  void _onScroll() {
    final held = _scroll.offset > 24;
    if (held == _held) return;
    setState(() {
      _held = held;
      _heldId = _lastId;
      _newWhileHeld = 0;
    });
  }

  bool _matches(MqttMessageRecord m) {
    if (m.outgoing ? !_view.streamOutgoing : !_view.streamIncoming) {
      return false;
    }
    if (_view.streamRetainedOnly && !m.retain) return false;
    return _words.every((w) => _matchesWord(m, w));
  }

  /// What was typed, word by word: `pump open` finds "open" on pump topics.
  List<String> get _words {
    final q = _view.streamQuery;
    if (q != _wordsOf) {
      _wordsOf = q;
      _split = [
        for (final w in q.trim().split(RegExp(r'\s+')))
          if (w.isNotEmpty) w,
      ];
    }
    return _split;
  }

  String? _wordsOf;
  List<String> _split = const [];

  bool _matchesWord(MqttMessageRecord m, String q) {
    if (TopicMatcher.isWildcard(q) && TopicMatcher.validateFilter(q) == null) {
      return TopicMatcher.matches(q, m.topic);
    }
    final lq = q.toLowerCase();
    if (m.topic.toLowerCase().contains(lq)) return true;
    final name = session.displayName(m.topic);
    if (name != null && name.toLowerCase().contains(lq)) return true;
    if (_view.streamPayloads) {
      final t = m.decoded.text;
      return t != null && t.toLowerCase().contains(lq);
    }
    return false;
  }

  /// Messages newer than [id], oldest first.
  Iterable<MqttMessageRecord> _newerThan(int id) {
    final s = session.stream;
    final n = session.streamLength;
    var i = n;
    while (i > 0 && s.elementAt(i - 1).id > id) {
      i--;
    }
    return s.skip(i);
  }

  void _sync() {
    if (_view.pausedAt != null) {
      if (_reset) {
        _items
          ..clear()
          ..addAll(_view.pausedStream.where(_matches));
        _start = 0;
        _lastId = _view.pausedStream.isEmpty ? -1 : _view.pausedStream.last.id;
        _reset = false;
      }
      return;
    }
    if (_reset || session.streamLength == 0) {
      _items.clear();
      _start = 0;
      _lastId = -1;
      _reset = false;
    }
    if (_held && _items.isNotEmpty) {
      for (final m in _newerThan(_heldId)) {
        if (_matches(m)) _newWhileHeld++;
        _heldId = m.id;
      }
      return;
    }
    for (final m in _newerThan(_lastId)) {
      if (_matches(m)) _items.add(m);
      _lastId = m.id;
    }
    // Forget what the buffer dropped.
    if (session.streamLength > 0) {
      final oldest = session.stream.first.id;
      while (_start < _items.length && _items[_start].id < oldest) {
        _start++;
      }
      if (_start > 1000) {
        _items.removeRange(0, _start);
        _start = 0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        _sync();
        final wide = isWide(context);
        final paused = _view.pausedAt != null;
        final total = paused ? _view.pausedStream.length : session.streamLength;
        final count = _items.length - _start;
        final dropped = session.streamDropped;
        final list = Column(
          children: [
            _toolbar(context, count, total),
            Expanded(
              child: count == 0
                  ? EmptyState(
                      icon: Icons.format_list_bulleted,
                      title: total == 0
                          ? l10n.noMessagesYet
                          : l10n.noMessagesMatchTheFilter,
                      message: total == 0
                          ? l10n.messagesAppearHereAsTheyArrive
                          : null,
                    )
                  : Stack(
                      children: [
                        Scrollbar(
                          controller: _scroll,
                          child: ListView.builder(
                            controller: _scroll,
                            keyboardDismissBehavior:
                                ScrollViewKeyboardDismissBehavior.onDrag,
                            itemCount: count + (dropped > 0 ? 1 : 0),
                            padding: const EdgeInsets.only(bottom: 24),
                            itemBuilder: (context, i) {
                              if (i == count) return _droppedNote(dropped);
                              final m = _items[_items.length - 1 - i];
                              return _StreamItem(
                                key: ValueKey(m.id),
                                message: m,
                                name: session.displayName(m.topic),
                                selected: wide && _selected?.id == m.id,
                                onTap: () => wide
                                    ? setState(() => _selected = m)
                                    : showMessageSheet(context, session, m),
                              );
                            },
                          ),
                        ),
                        if (_held && !paused)
                          Positioned(
                            top: 8,
                            left: 0,
                            right: 0,
                            child: Center(
                              child: FilledButton.icon(
                                onPressed: () => _scroll.animateTo(
                                  0,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOut,
                                ),
                                icon: const Icon(Icons.arrow_upward, size: 18),
                                label: Text(
                                  _newWhileHeld == 0
                                      ? l10n.newest
                                      : l10n.newLabel3(
                                          Fmt.compact(_newWhileHeld),
                                        ),
                                ),
                              ),
                            ),
                          ),
                      ],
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
                  ? DetailPlaceholder(
                      icon: Icons.touch_app_outlined,
                      text: l10n.selectAMessageToInspectIt,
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

  Widget _droppedNote(int dropped) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
    child: Text(
      l10n.olderMessageOlderMessagesLeftThe(
        Fmt.compact(dropped),
        Fmt.compact(session.streamLimit),
        PayloadCodec.formatBytes(BrokerSession.maxStreamCost),
        dropped,
      ),
      style: Theme.of(context).textTheme.bodySmall
          ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
    ),
  );

  Widget _toolbar(BuildContext context, int shown, int total) {
    final theme = Theme.of(context);
    final v = _view;
    final limits = [
      if (!v.streamIncoming) l10n.publishedOnly,
      if (!v.streamOutgoing) l10n.receivedOnly,
      if (v.streamRetainedOnly) l10n.retainedOnly,
      if (!v.streamPayloads) l10n.topicsOnly,
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 4, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: FilterField(
                  controller: _filter,
                  hint: l10n.textOrWildcardEGHome,
                  onChanged: (q) {
                    v.streamQuery = q;
                    _refilter();
                  },
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: l10n.filter,
                icon: Icon(
                  Icons.filter_list,
                  color: limits.isEmpty ? null : theme.colorScheme.primary,
                ),
                onSelected: (f) {
                  f();
                  _refilter();
                },
                itemBuilder: (_) => [
                  CheckedPopupMenuItem(
                    value: () {
                      v.streamIncoming = !v.streamIncoming;
                      if (!v.streamIncoming) v.streamOutgoing = true;
                    },
                    checked: v.streamIncoming,
                    child: Text(l10n.received),
                  ),
                  CheckedPopupMenuItem(
                    value: () {
                      v.streamOutgoing = !v.streamOutgoing;
                      if (!v.streamOutgoing) v.streamIncoming = true;
                    },
                    checked: v.streamOutgoing,
                    child: Text(l10n.publishedHere),
                  ),
                  CheckedPopupMenuItem(
                    value: () => v.streamRetainedOnly = !v.streamRetainedOnly,
                    checked: v.streamRetainedOnly,
                    child: Text(l10n.retainedOnly2),
                  ),
                  CheckedPopupMenuItem(
                    value: () => v.streamPayloads = !v.streamPayloads,
                    checked: v.streamPayloads,
                    child: Text(l10n.searchInPayloads),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: () {
                      session.clearStream();
                      if (v.pausedAt != null) v.pause(const []);
                    },
                    child: Text(l10n.clearStream),
                  ),
                ],
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 4, right: 8),
            child: Text(
              [
                shown == total
                    ? l10n.messageMessages(Fmt.compact(total), total)
                    : l10n.ofMessages(Fmt.compact(shown), Fmt.compact(total)),
                ...limits,
              ].join(' · '),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StreamItem extends StatelessWidget {
  const _StreamItem({
    super.key,
    required this.message,
    required this.name,
    required this.onTap,
    this.selected = false,
  });
  final MqttMessageRecord message;

  /// Friendly name, if the topic has one.
  final String? name;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final m = message;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final small = theme.textTheme.bodySmall?.copyWith(
      color: scheme.onSurfaceVariant,
    );
    final delivery = m.outgoing ? describeDelivery(m) : null;
    final title = name != null
        ? theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)
        : AppTheme.mono(
            context,
            size: 13,
            weight: FontWeight.w600,
            color: scheme.onSurface,
          );
    final compact = context.select<AppSettings, bool>((s) => s.compact);
    return InkWell(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: selected
              ? scheme.primaryContainer
              : m.outgoing
              ? context.colors.outgoing.withValues(alpha: 0.07)
              : null,
          border: Border(bottom: BorderSide(color: scheme.outlineVariant)),
        ),
        padding: EdgeInsets.fromLTRB(
          12,
          compact ? 10 : 8,
          12,
          compact ? 10 : 8,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (delivery != null) ...[
                  Icon(
                    Icons.north_east,
                    size: 14,
                    color: context.colors.outgoing,
                    semanticLabel: l10n.publishedHere,
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  // The end of a topic says most, so give it two lines
                  // rather than cutting it off.
                  child: compact
                      ? NameAndValue(
                          nameShare: 0.5,
                          name: TopicText(
                            name ?? m.topic,
                            style: title,
                            endOnly: true,
                          ),
                          value: PayloadLine(m, size: 12.5),
                        )
                      : Text(
                          name ?? m.topic,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: title,
                        ),
                ),
                const SizedBox(width: 8),
                if (delivery != null) ...[
                  Icon(
                    delivery.icon,
                    size: 14,
                    color: deliveryColor(context, m),
                    semanticLabel: delivery.label,
                  ),
                  const SizedBox(width: 6),
                ],
                if (m.retain) ...[const RetainTag(), const SizedBox(width: 6)],
                Text(Fmt.time(m.timestamp, millis: !compact), style: small),
              ],
            ),
            if (!compact) ...[
              const SizedBox(height: 2),
              PayloadLine(m, maxLines: 2),
            ],
          ],
        ),
      ),
    );
  }
}
