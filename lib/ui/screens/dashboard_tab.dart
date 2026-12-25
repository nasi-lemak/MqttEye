import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/formatters.dart';
import '../../core/image_sniffer.dart';
import '../../core/payload_codec.dart';
import '../../core/topic_matcher.dart';
import '../../core/topic_tree.dart';
import '../../models/dashboard.dart';
import '../../models/mqtt_message.dart';
import '../../services/broker_session.dart';
import '../../services/mqtt_transport.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/gauge.dart';
import '../widgets/publish_safety.dart';
import '../widgets/value_chart.dart';
import 'compare_screen.dart';
import 'kiosk_screen.dart';
import 'tile_editor.dart';
import 'topic_detail_screen.dart';
import 'topic_tree_tab.dart';

/// Grid of tiles that show values and send commands (like MQTT Dash or
/// IoT MQTT Panel).
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key, required this.session, this.kiosk = false});
  final BrokerSession session;

  /// Full-screen display: no editing, no navigation away.
  final bool kiosk;

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  bool _editing = false;
  Timer? _ticker;

  BrokerSession get session => widget.session;

  @override
  void initState() {
    super.initState();
    // Refresh "x ago" labels.
    _ticker = Timer.periodic(const Duration(seconds: 5), (_) {
      if (mounted && TickerMode.valuesOf(context).enabled) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _edit([DashboardTile? tile]) async {
    await showTileEditor(
      context,
      session,
      tile: tile,
      page: session.currentPageId,
    );
  }

  Future<void> _addPage(BuildContext context) async {
    final name = await promptText(
      context,
      title: 'New dashboard page',
      label: 'Name',
      hint: 'e.g. Garage',
      confirmLabel: 'Add',
    );
    if (name != null) session.addPage(name);
  }

  @override
  Widget build(BuildContext context) {
    return LiveBuilder(
      listenable: session,
      builder: (context) {
        final pages = session.pages;
        final tiles = session.tilesOnPage(session.currentPageId);
        final showPages = pages.length > 1 || (_editing && !widget.kiosk);
        return Scaffold(
          backgroundColor: Colors.transparent,
          body: session.tiles.isEmpty && pages.length == 1
              ? EmptyState(
                  icon: Icons.dashboard_customize_outlined,
                  title: 'Build your dashboard',
                  message:
                      'Add tiles to watch values, gauges and charts, or to '
                      'control devices with switches, buttons and sliders. '
                      'You can also pin topics from the tree.',
                  action: FilledButton.icon(
                    onPressed: _edit,
                    icon: const Icon(Icons.add),
                    label: const Text('Add tile'),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, box) {
                    const pad = 12.0, gap = 10.0;
                    // Fewer columns when the font is large.
                    final tile =
                        MediaQuery.textScalerOf(context).scale(10) /
                        10 *
                        (box.maxWidth < 600 ? 138 : 190);
                    final cols = max(
                      1,
                      ((box.maxWidth - pad * 2 + gap) / (tile + gap)).floor(),
                    );
                    final w =
                        (box.maxWidth - pad * 2 - gap * (cols - 1)) / cols;
                    return ListView(
                      padding: EdgeInsets.fromLTRB(pad, 8, pad, 16),
                      children: [
                        if (!widget.kiosk)
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${tiles.length} tile${tiles.length == 1 ? '' : 's'}',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                              if (pages.length == 1 && !_editing)
                                IconButton(
                                  tooltip: 'Add page',
                                  icon: const Icon(Icons.post_add),
                                  onPressed: () => _addPage(context),
                                ),
                              IconButton(
                                tooltip: 'Add tile',
                                icon: const Icon(Icons.add),
                                onPressed: _edit,
                              ),
                              IconButton(
                                tooltip: 'Full screen (kiosk)',
                                icon: const Icon(Icons.fullscreen),
                                onPressed: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        KioskScreen(session: session),
                                  ),
                                ),
                              ),
                              TextButton.icon(
                                onPressed: () =>
                                    setState(() => _editing = !_editing),
                                icon: Icon(
                                  _editing ? Icons.check : Icons.edit_outlined,
                                  size: 18,
                                ),
                                label: Text(_editing ? 'Done' : 'Edit'),
                              ),
                            ],
                          ),
                        if (showPages)
                          _PageBar(
                            session: session,
                            editing: _editing && !widget.kiosk,
                            onAdd: () => _addPage(context),
                          ),
                        if (tiles.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48),
                            child: Center(
                              child: Text(
                                widget.kiosk ? 'No tiles on this page' : 'No tiles on this page yet. Tap + above to add one.',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                          ),
                        Wrap(
                          spacing: gap,
                          runSpacing: gap,
                          children: [
                            for (final t in tiles)
                              SizedBox(
                                key: ValueKey(t.id),
                                width: t.wide ? box.maxWidth - pad * 2 : w,
                                child: _TileCard(
                                  session: session,
                                  tile: t,
                                  editing: _editing && !widget.kiosk,
                                  kiosk: widget.kiosk,
                                  onEdit: () => _edit(t),
                                ),
                              ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
        );
      },
    );
  }
}

/// Switches between dashboard pages; long-press a page to rename or delete.
class _PageBar extends StatelessWidget {
  const _PageBar({
    required this.session,
    required this.editing,
    required this.onAdd,
  });
  final BrokerSession session;
  final bool editing;
  final VoidCallback onAdd;

  Future<void> _manage(BuildContext context, DashboardPage page) async {
    final canDelete = session.pages.length > 1;
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text('Rename "${page.name}"'),
              onTap: () => Navigator.pop(ctx, 'rename'),
            ),
            if (canDelete)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: context.colors.danger,
                ),
                title: const Text('Delete page'),
                subtitle: const Text('Its tiles move to the first page'),
                onTap: () => Navigator.pop(ctx, 'delete'),
              ),
          ],
        ),
      ),
    );
    if (!context.mounted) return;
    if (action == 'rename') {
      final name = await promptText(
        context,
        title: 'Rename page',
        initial: page.name,
        label: 'Name',
      );
      if (name != null) session.renamePage(page.id, name);
    } else if (action == 'delete') {
      session.removePage(page.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = session.pages;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final (i, p) in pages.indexed)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: GestureDetector(
                  onLongPress: () => _manage(context, p),
                  child: ChoiceChip(
                    label: Text(p.name),
                    selected: session.currentPage == i,
                    showCheckmark: false,
                    onSelected: (_) => session.currentPage = i,
                  ),
                ),
              ),
            if (editing)
              ActionChip(
                avatar: const Icon(Icons.add, size: 16),
                label: const Text('Page'),
                onPressed: onAdd,
              ),
          ],
        ),
      ),
    );
  }
}

class _TileCard extends StatelessWidget {
  const _TileCard({
    required this.session,
    required this.tile,
    required this.editing,
    required this.onEdit,
    this.kiosk = false,
  });

  final BrokerSession session;
  final DashboardTile tile;
  final bool editing;
  final bool kiosk;
  final VoidCallback onEdit;

  bool get _subscribed {
    if (tile.topic.isEmpty) return true;
    return session.profile.subscriptions.any(
      (s) => s.enabled && TopicMatcher.matches(s.filter, tile.topic),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final node = tile.topic.isEmpty ? null : session.tree.find(tile.topic);
    final m = node?.last;
    final accent = tile.color == null
        ? theme.colorScheme.primary
        : Color(tile.color!);
    final grow = MediaQuery.textScalerOf(context).scale(10) / 10;
    final height = switch (tile.type) {
      TileType.chart => 220.0,
      TileType.image => 260.0,
      _ => 144.0 * grow,
    };

    final body = switch (tile.type) {
      TileType.value => _ValueBody(
        session: session,
        tile: tile,
        node: node,
        accent: accent,
      ),
      TileType.gauge => _GaugeBody(
        session: session,
        tile: tile,
        node: node,
        accent: accent,
      ),
      TileType.toggle => _ToggleBody(session: session, tile: tile, message: m),
      TileType.button => _ButtonBody(
        session: session,
        tile: tile,
        accent: accent,
      ),
      TileType.slider => _SliderBody(session: session, tile: tile, message: m),
      TileType.text => _TextBody(session: session, tile: tile),
      TileType.chart => _ChartBody(
        session: session,
        tile: tile,
        accent: accent,
      ),
      TileType.image => _ImageBody(session: session, tile: tile, node: node),
    };

    return SizedBox(
      height: height,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: editing
              ? onEdit
              : (kiosk || tile.type.isControl || tile.topic.isEmpty)
              ? null
              : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        TopicDetailScreen(session: session, topic: tile.topic),
                  ),
                ),
          // A wall display must not be changed by a long touch.
          onLongPress: kiosk ? null : onEdit,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 4,
                      height: 14,
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        tile.displayTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (!_subscribed)
                      Tooltip(
                        message:
                            'Not covered by any active subscription, so no '
                            'state will arrive',
                        child: Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: context.colors.warning,
                        ),
                      ),
                    if (editing) ...[
                      _mini(
                        Icons.chevron_left,
                        'Move earlier',
                        () => session.moveTile(tile.id, -1),
                      ),
                      _mini(
                        Icons.chevron_right,
                        'Move later',
                        () => session.moveTile(tile.id, 1),
                      ),
                      _mini(Icons.edit_outlined, 'Edit', onEdit),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Expanded(child: body),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _mini(IconData icon, String tip, VoidCallback onTap) => SizedBox(
    width: 30,
    height: 26,
    child: IconButton(
      padding: EdgeInsets.zero,
      iconSize: 18,
      tooltip: tip,
      icon: Icon(icon),
      onPressed: onTap,
    ),
  );
}

String _format(Object? v) {
  if (v == null) return '—';
  if (v is double) return Fmt.number(v);
  if (v is Map || v is List) return PayloadCodec.prettyJson(v);
  return '$v';
}

/// When the value arrived, or that none has.
class _Footer extends StatelessWidget {
  const _Footer({required this.session, required this.node});
  final BrokerSession session;
  final TopicNode? node;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = node?.last;
    if (m == null) {
      return Text(
        'Nothing received yet',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    return TopicAge(session: session, node: node!, message: m, suffix: ' ago');
  }
}

class _ValueBody extends StatelessWidget {
  const _ValueBody({
    required this.session,
    required this.tile,
    required this.node,
    required this.accent,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final TopicNode? node;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = node?.last;
    final value = m == null ? null : tile.extract(m);
    final series = <double>[
      if (node != null)
        // Only the tail feeds the sparkline; don't walk long histories.
        for (final h in node!.history.skip(max(0, node!.history.length - 60)))
          ?tile.numeric(h),
    ];
    final isScalar = value != null && value is! Map && value is! List;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: isScalar || value == null
              ? Align(
                  alignment: Alignment.centerLeft,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: switch (m == null ? null : tile.numeric(m)) {
                              final n?
                                  when tile.isConverted ||
                                      tile.decimals != null =>
                                tile.formatNumber(n),
                              _ => _format(value),
                            },
                          ),
                          if (tile.unit.isNotEmpty && value != null)
                            TextSpan(
                              text: ' ${tile.unit}',
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      maxLines: 2,
                      style: theme.textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : Text(
                  PayloadCodec.preview(m!.decoded, m.payload, maxLength: 160),
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(context, size: 12),
                ),
        ),
        if (series.length >= 2)
          Sparkline(
            values: series.length > 60
                ? series.sublist(series.length - 60)
                : series,
            height: 22,
            color: accent,
          ),
        const SizedBox(height: 4),
        _Footer(session: session, node: node),
      ],
    );
  }
}

class _GaugeBody extends StatelessWidget {
  const _GaugeBody({
    required this.session,
    required this.tile,
    required this.node,
    required this.accent,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final TopicNode? node;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final message = node?.last;
    final v = message == null ? null : tile.numeric(message);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Gauge(
            value: v,
            min: tile.min,
            max: tile.max,
            color: accent,
            label: v == null
                ? '—'
                : '${tile.formatNumber(v)}${tile.unit.isEmpty ? '' : ' ${tile.unit}'}',
          ),
        ),
        _Footer(session: session, node: node),
      ],
    );
  }
}

/// Publishes [value] for a control tile: asks first when the tile wants
/// confirmation, gives haptic feedback, and shows errors in a snackbar.
Future<bool> _send(
  BuildContext context,
  BrokerSession session,
  DashboardTile tile,
  String value,
) async {
  final asks = session.needsConfirmation;
  if (!await mayPublish(
        context,
        session,
        action: 'Publish from "${tile.displayTitle}"?',
        request: PublishRequest(
          topic: tile.effectiveCommandTopic,
          payload: Uint8List.fromList(utf8.encode(value)),
          qos: tile.qos,
          retain: tile.retain,
        ),
        danger: tile.retain && value.isEmpty
            ? 'An empty retained message removes the value the broker has '
                  'stored for this topic, for everyone.'
            : null,
      ) ||
      !context.mounted) {
    return false;
  }
  if (tile.confirm && !asks) {
    final shown = value.length > 60 ? '${value.substring(0, 60)}…' : value;
    final ok = await confirm(
      context,
      title: '${tile.displayTitle}?',
      message:
          'Send ${shown.isEmpty ? 'an empty message' : '"$shown"'} to '
          '${tile.effectiveCommandTopic}?',
      confirmLabel: 'Send',
    );
    if (!ok || !context.mounted) return false;
  }
  try {
    final rec = session.publishFromTile(tile, value, confirmed: true);
    if (tile.type == TileType.button || tile.type == TileType.text) {
      showDeliverySnack(context, session, rec);
    }
    HapticFeedback.lightImpact();
    return true;
  } catch (e) {
    showSnack(context, 'Publish failed: $e', error: true);
    return false;
  }
}

class _ToggleBody extends StatefulWidget {
  const _ToggleBody({
    required this.session,
    required this.tile,
    required this.message,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final MqttMessageRecord? message;

  @override
  State<_ToggleBody> createState() => _ToggleBodyState();
}

class _ToggleBodyState extends State<_ToggleBody> {
  /// Optimistic state until the device reports back.
  bool? _pending;

  /// Nothing came back on the state topic in time.
  bool _unanswered = false;
  int? _pendingSince;
  Timer? _timeout;

  @override
  void didUpdateWidget(_ToggleBody old) {
    super.didUpdateWidget(old);
    if (widget.message?.id != _pendingSince &&
        (_pending != null || _unanswered)) {
      // A new state message arrived; trust it.
      _pending = null;
      _unanswered = false;
      _timeout?.cancel();
    }
  }

  @override
  void dispose() {
    _timeout?.cancel();
    super.dispose();
  }

  Future<void> _set(bool on) async {
    final t = widget.tile;
    if (!await _send(
          context,
          widget.session,
          t,
          on ? t.onPayload : t.offPayload,
        ) ||
        !mounted) {
      return;
    }
    setState(() {
      _pending = on;
      _unanswered = false;
      _pendingSince = widget.message?.id;
    });
    _timeout?.cancel();
    _timeout = Timer(const Duration(seconds: 4), () {
      if (!mounted) return;
      setState(() {
        _pending = null;
        _unanswered = true;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = widget.message;
    final reported = m == null ? null : widget.tile.isOn(m);
    final known = _pending ?? reported;
    final on = known ?? false;
    final label = _pending != null
        ? 'Sent…'
        : reported == null
        ? 'Unknown'
        : (reported ? 'On' : 'Off');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    color: on ? theme.colorScheme.primary : null,
                  ),
                ),
              ),
              if (known == null)
                // A switch would have to claim one of the two.
                for (final v in const [false, true])
                  TextButton(
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      padding: EdgeInsets.zero,
                    ),
                    onPressed: widget.session.canPublish ? () => _set(v) : null,
                    child: Text(v ? 'On' : 'Off'),
                  )
              else
                Transform.scale(
                  scale: 1.2,
                  child: Switch(
                    value: on,
                    onChanged: widget.session.canPublish ? _set : null,
                  ),
                ),
            ],
          ),
        ),
        if (_unanswered)
          Text(
            'No new state reported',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall?.copyWith(
              color: context.colors.warning,
            ),
          )
        else
          _Footer(
            session: widget.session,
            node: widget.session.tree.find(widget.tile.topic),
          ),
      ],
    );
  }
}

class _ButtonBody extends StatelessWidget {
  const _ButtonBody({
    required this.session,
    required this.tile,
    required this.accent,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor:
                ThemeData.estimateBrightnessForColor(accent) == Brightness.dark
                ? Colors.white
                : Colors.black,
          ),
          onPressed: session.canPublish
              ? () => _send(context, session, tile, tile.payload)
              : null,
          child: Text(
            tile.payload.isEmpty ? 'Send' : tile.payload,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }
}

class _SliderBody extends StatefulWidget {
  const _SliderBody({
    required this.session,
    required this.tile,
    required this.message,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final MqttMessageRecord? message;

  @override
  State<_SliderBody> createState() => _SliderBodyState();
}

class _SliderBodyState extends State<_SliderBody> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    final t = widget.tile;
    final theme = Theme.of(context);
    final lo = t.min, hi = t.max > t.min ? t.max : t.min + 1;
    final reported = widget.message == null ? null : t.numeric(widget.message!);
    final shown = _drag ?? reported;
    final v = (shown ?? lo).clamp(lo, hi).toDouble();
    final divisions = t.step > 0 ? ((hi - lo) / t.step).round() : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          shown == null
              ? 'Unknown'
              : '${Fmt.number(shown)}${t.unit.isEmpty ? '' : ' ${t.unit}'}'
                    '${shown < lo || shown > hi ? ' (outside the slider)' : ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        Expanded(
          child: Slider(
            value: v,
            min: lo,
            max: hi,
            divisions: divisions != null && divisions > 0 && divisions <= 1000
                ? divisions
                : null,
            label: Fmt.number(v),
            onChanged: widget.session.canPublish
                ? (x) => setState(() => _drag = x)
                : null,
            onChangeEnd: (x) async {
              await _send(context, widget.session, t, t.render(Fmt.number(x)));
              if (mounted) setState(() => _drag = null);
            },
          ),
        ),
        _Footer(
          session: widget.session,
          node: widget.session.tree.find(widget.tile.topic),
        ),
      ],
    );
  }
}

class _TextBody extends StatefulWidget {
  const _TextBody({required this.session, required this.tile});
  final BrokerSession session;
  final DashboardTile tile;

  @override
  State<_TextBody> createState() => _TextBodyState();
}

class _TextBodyState extends State<_TextBody> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_c.text.isEmpty) return;
    if (await _send(
          context,
          widget.session,
          widget.tile,
          widget.tile.render(_c.text),
        ) &&
        mounted) {
      _c.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: TextField(
        controller: _c,
        enabled: widget.session.canPublish,
        textInputAction: TextInputAction.send,
        onSubmitted: (_) => _submit(),
        decoration: InputDecoration(
          hintText: widget.tile.effectiveCommandTopic,
          suffixIcon: IconButton(
            tooltip: 'Send',
            icon: const Icon(Icons.send),
            onPressed: _submit,
          ),
        ),
      ),
    );
  }
}

class _ChartBody extends StatelessWidget {
  const _ChartBody({
    required this.session,
    required this.tile,
    required this.accent,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final series = buildSeries(
      session,
      tile.allSeries,
      firstColor: accent,
    ).where((s) => s.points.length >= 2).toList();
    if (series.isEmpty) {
      return Center(
        child: Text(
          'Waiting for numeric data',
          style: Theme.of(context).textTheme.bodySmall,
        ),
      );
    }
    return Column(
      children: [
        Expanded(child: MultiChart(series: series)),
        if (series.length > 1)
          Wrap(
            spacing: 10,
            children: [
              for (final s in series)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircleAvatar(radius: 4, backgroundColor: s.color),
                    const SizedBox(width: 4),
                    Text(
                      s.label.split('/').last,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

class _ImageBody extends StatelessWidget {
  const _ImageBody({
    required this.session,
    required this.tile,
    required this.node,
  });
  final BrokerSession session;
  final DashboardTile tile;
  final TopicNode? node;

  @override
  Widget build(BuildContext context) {
    final m = node?.last;
    PayloadImage? image;
    if (m != null) {
      if (tile.field.trim().isEmpty) {
        image = ImageSniffer.detect(m.payload);
      } else if (tile.extract(m) case final String s) {
        image = ImageSniffer.detect(Uint8List.fromList(utf8.encode(s)));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: image == null
              ? Center(
                  child: Text(
                    m == null ? 'Waiting for an image' : 'Not an image',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: Image.memory(
                    image.bytes,
                    fit: BoxFit.contain,
                    gaplessPlayback: true,
                    errorBuilder: (_, _, _) =>
                        const Center(child: Icon(Icons.broken_image_outlined)),
                  ),
                ),
        ),
        const SizedBox(height: 4),
        _Footer(session: session, node: node),
      ],
    );
  }
}
