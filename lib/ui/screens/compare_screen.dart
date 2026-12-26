import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../core/payload_codec.dart';
import '../../models/dashboard.dart';
import '../../services/broker_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/topic_field.dart';
import '../widgets/value_chart.dart';
import '../../l10n/l10n.dart';

/// Points of one series, reused until its topic's history changes (charts
/// rebuild several times a second on busy brokers).
class _CachedPoints {
  _CachedPoints(this.stamp, this.points);
  final String stamp;
  final List<ChartPoint> points;
}

final _seriesCache = Expando<Map<String, _CachedPoints>>();

List<ChartPoint> _points(BrokerSession session, SeriesRef ref) {
  final h = session.tree.find(ref.topic)?.history;
  if (h == null || h.isEmpty) return const [];
  final cache = _seriesCache[session] ??= {};
  final key = '${ref.topic}|${ref.field}|${ref.scale}|${ref.offset}';
  final stamp =
      '${h.length}|${h.first.id}|${h.last.id}|${session.tree.structureVersion}';
  final hit = cache[key];
  if (hit != null && hit.stamp == stamp) return hit.points;
  final points = [
    for (final m in h)
      if (ref.valueOf(m) case final v?) ChartPoint(m.timestamp, v),
  ];
  if (cache.length > 64) cache.clear();
  cache[key] = _CachedPoints(stamp, points);
  return points;
}

/// Builds chart series from the session's history for [refs].
List<ChartSeries> buildSeries(
  BrokerSession session,
  List<SeriesRef> refs, {
  Duration? window,
  Color? firstColor,
}) {
  final since = window == null ? null : DateTime.now().subtract(window);
  return [
    for (var i = 0; i < refs.length; i++)
      ChartSeries(
        label: refs[i].field.isEmpty
            ? session.label(refs[i].topic)
            : '${session.label(refs[i].topic)} › ${refs[i].field}',
        color: i == 0 && firstColor != null
            ? firstColor
            : seriesPalette[i % seriesPalette.length],
        points: since == null
            ? _points(session, refs[i])
            : [
                for (final p in _points(session, refs[i]))
                  if (p.time.isAfter(since)) p,
              ],
      ),
  ];
}

/// Plots several topics / JSON fields on one chart.
class CompareScreen extends StatefulWidget {
  const CompareScreen({
    super.key,
    required this.session,
    this.initial = const [],
  });
  final BrokerSession session;
  final List<SeriesRef> initial;

  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  late final List<SeriesRef> _refs = [...widget.initial];
  Duration? _window;
  bool _normalize = false;

  static List<(String, Duration?)> get _windows => [
    (l10n.all, null),
    (l10n.min2, const Duration(minutes: 5)),
    (l10n.n15Min, const Duration(minutes: 15)),
    ('1 h', const Duration(hours: 1)),
  ];

  Future<void> _add() async {
    final ref = await showModalBottomSheet<SeriesRef>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _SeriesPicker(session: widget.session),
    );
    if (ref != null && !_refs.contains(ref)) setState(() => _refs.add(ref));
  }

  void _pin() {
    if (_refs.isEmpty) return;
    widget.session.saveTile(
      DashboardTile(
        type: TileType.chart,
        title: _refs.length == 1 ? _refs.first.label : l10n.comparison,
        topic: _refs.first.topic,
        field: _refs.first.field,
        series: _refs.skip(1).toList(),
        wide: true,
      ),
    );
    showSnack(context, l10n.addedToDashboard);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.compare),
        actions: [
          IconButton(
            tooltip: l10n.addToDashboard,
            icon: const Icon(Icons.dashboard_customize_outlined),
            onPressed: _refs.isEmpty ? null : _pin,
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _add,
        icon: const Icon(Icons.add),
        label: Text(l10n.addTopic),
      ),
      body: ListenableBuilder(
        listenable: widget.session,
        builder: (context, _) {
          final series = buildSeries(widget.session, _refs, window: _window);
          final plotted = series.where((s) => s.points.length >= 2).toList();
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  for (final (label, w) in _windows)
                    ChoiceChip(
                      label: Text(label),
                      selected: _window == w,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _window = w),
                    ),
                  FilterChip(
                    label: Text(l10n.ownScaleEach),
                    tooltip: l10n.stretchEveryLineToTheFull,
                    selected: _normalize,
                    onSelected: (v) => setState(() => _normalize = v),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 280,
                child: _refs.isEmpty
                    ? EmptyState(
                        icon: Icons.stacked_line_chart,
                        title: l10n.pickTopicsToCompare,
                        message: l10n.addTwoOrMoreNumericTopics,
                      )
                    : plotted.isEmpty
                    ? Center(child: Text(l10n.waitingForNumericData))
                    : MultiChart(series: plotted, normalize: _normalize),
              ),
              if (_window case final w?)
                if (plotted.isNotEmpty)
                  if (plotted
                          .map((s) => s.points.first.time)
                          .reduce((a, b) => a.isBefore(b) ? a : b)
                      case final first
                      when DateTime.now().difference(first) < w * 0.9)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.compareShorter(Fmt.time(first, millis: false)),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
              const SizedBox(height: 16),
              for (var i = 0; i < series.length; i++)
                _legendRow(context, theme, series[i], i),
            ],
          );
        },
      ),
    );
  }

  Widget _legendRow(
    BuildContext context,
    ThemeData theme,
    ChartSeries s,
    int i,
  ) {
    final values = s.points.map((p) => p.value).toList();
    String stat(String label, double? v) =>
        '$label ${v == null ? '—' : Fmt.number(v)}';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(radius: 7, backgroundColor: s.color),
        title: Text(s.label, style: AppTheme.mono(context, size: 12.5)),
        subtitle: Text(
          values.isEmpty
              ? l10n.noNumericDataInTheSelected
              : [
                  stat(l10n.statLast, values.last),
                  stat(l10n.statMin, values.reduce((a, b) => a < b ? a : b)),
                  stat(l10n.statMax, values.reduce((a, b) => a > b ? a : b)),
                  l10n.pts(values.length),
                ].join(' · '),
          style: theme.textTheme.bodySmall,
        ),
        trailing: IconButton(
          tooltip: l10n.remove2(s.label),
          icon: const Icon(Icons.close),
          onPressed: () => setState(() => _refs.removeAt(i)),
        ),
      ),
    );
  }
}

class _SeriesPicker extends StatefulWidget {
  const _SeriesPicker({required this.session});
  final BrokerSession session;

  @override
  State<_SeriesPicker> createState() => _SeriesPickerState();
}

class _SeriesPickerState extends State<_SeriesPicker> {
  final _topic = TextEditingController();

  @override
  void dispose() {
    _topic.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final m = widget.session.tree.find(_topic.text.trim())?.last;
    final fields = m == null
        ? const <String>[]
        : PayloadCodec.numericFields(m.decoded).keys.toList();
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.addTopic, style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          TopicField(
            controller: _topic,
            topics: () => widget.session.tree.allTopics
                .where(
                  (n) => PayloadCodec.numericFields(n.last!.decoded).isNotEmpty,
                )
                .map((n) => n.path),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          if (m == null)
            Text(l10n.typeOrPickATopicThat, style: theme.textTheme.bodySmall)
          else if (fields.isEmpty)
            Text(
              l10n.theLatestValueOnThisTopic,
              style: theme.textTheme.bodySmall,
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final f in fields)
                  ActionChip(
                    label: Text(
                      f.isEmpty ? l10n.wholeValue : f,
                      style: AppTheme.mono(context, size: 12),
                    ),
                    onPressed: () => Navigator.pop(
                      context,
                      SeriesRef(topic: _topic.text.trim(), field: f),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
