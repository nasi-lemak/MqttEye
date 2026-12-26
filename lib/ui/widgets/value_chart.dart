import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';
import '../../l10n/l10n.dart';

class ChartPoint {
  const ChartPoint(this.time, this.value);
  final DateTime time;
  final double value;
}

/// One line in a [MultiChart].
class ChartSeries {
  const ChartSeries({
    required this.label,
    required this.color,
    required this.points,
  });
  final String label;
  final Color color;
  final List<ChartPoint> points;
}

/// Distinct colours for chart series.
const seriesPalette = <Color>[
  Color(0xFF3F7CF4),
  Color(0xFFF5A623),
  Color(0xFF2BB673),
  Color(0xFFE5484D),
  Color(0xFF7B61FF),
  Color(0xFF00B8D9),
  Color(0xFFFF6F91),
  Color(0xFF8D6E63),
];

/// Interactive time series chart for a single numeric value.
class ValueChart extends StatelessWidget {
  const ValueChart({
    super.key,
    required this.points,
    this.color,
    this.stepped = false,
  });

  final List<ChartPoint> points;
  final Color? color;
  final bool stepped;

  @override
  Widget build(BuildContext context) => MultiChart(
    series: [
      ChartSeries(
        label: '',
        color: color ?? Theme.of(context).colorScheme.primary,
        points: points,
      ),
    ],
    stepped: stepped,
  );
}

/// Time series chart with one or more lines sharing a time axis.
///
/// With [normalize], each series is scaled to 0–100 % of its own range so
/// values with different units can be compared; tooltips still show the
/// real values.
class MultiChart extends StatelessWidget {
  const MultiChart({
    super.key,
    required this.series,
    this.stepped = false,
    this.normalize = false,
  });

  final List<ChartSeries> series;
  final bool stepped;
  final bool normalize;

  /// Most points drawn per line; longer series are reduced (keeping each
  /// bucket's minimum and maximum, so spikes stay visible).
  static const maxDrawnPoints = 600;

  /// [points] reduced to at most about [max] points by min/max bucketing.
  static List<ChartPoint> downsample(
    List<ChartPoint> points, [
    int max = maxDrawnPoints,
  ]) {
    if (points.length <= max) return points;
    final buckets = max ~/ 2;
    final size = (points.length / buckets).ceil();
    final out = <ChartPoint>[];
    for (var start = 0; start < points.length; start += size) {
      final end = (start + size).clamp(0, points.length);
      var lo = start, hi = start;
      for (var i = start + 1; i < end; i++) {
        if (points[i].value < points[lo].value) lo = i;
        if (points[i].value > points[hi].value) hi = i;
      }
      if (lo == hi) {
        out.add(points[lo]);
      } else {
        out
          ..add(points[lo < hi ? lo : hi])
          ..add(points[lo < hi ? hi : lo]);
      }
    }
    // Always end on the latest value.
    if (!identical(out.last, points.last)) out.add(points.last);
    return out;
  }

  /// [points] with a null wherever nothing arrived for much longer than
  /// usual, so the chart doesn't draw values nobody sent.
  static List<ChartPoint?> withGaps(List<ChartPoint> points) {
    if (points.length < 4) return points;
    final gaps = [
      for (var i = 1; i < points.length; i++)
        points[i].time.difference(points[i - 1].time).inMilliseconds,
    ];
    final sorted = [...gaps]..sort();
    final limit = max(sorted[sorted.length ~/ 2] * 5, 5000);
    return [
      points.first,
      for (var i = 1; i < points.length; i++) ...[
        if (gaps[i - 1] > limit) null,
        points[i],
      ],
    ];
  }

  /// Reduces each piece between gaps by itself: afterwards, a gap could not
  /// be told from the distance between two points that are left.
  static List<ChartPoint?> thinned(List<ChartPoint?> points) {
    if (points.length <= maxDrawnPoints) return points;
    final out = <ChartPoint?>[];
    var piece = <ChartPoint>[];
    void close() {
      if (piece.isEmpty) return;
      final share = maxDrawnPoints * piece.length ~/ points.length;
      out.addAll(downsample(piece, max(4, share)));
      piece = [];
    }

    for (final p in points) {
      if (p == null) {
        close();
        out.add(null);
      } else {
        piece.add(p);
      }
    }
    close();
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = [
      for (final s in series)
        if (s.points.isNotEmpty) s,
    ];
    if (active.isEmpty) return const SizedBox.shrink();

    final t0 = active
        .map((s) => s.points.first.time.millisecondsSinceEpoch)
        .reduce(min)
        .toDouble();
    double x(ChartPoint p) => (p.time.millisecondsSinceEpoch - t0) / 1000.0;

    final ranges = [
      for (final s in active)
        (
          s.points.map((p) => p.value).reduce(min),
          s.points.map((p) => p.value).reduce(max),
        ),
    ];
    double y(int i, double v) {
      if (!normalize) return v;
      final (lo, hi) = ranges[i];
      return hi == lo ? 50 : (v - lo) / (hi - lo) * 100;
    }

    final bars = <LineChartBarData>[];
    // Points as drawn, with null where the line is interrupted.
    final drawn = <List<ChartPoint?>>[];
    for (var i = 0; i < active.length; i++) {
      final s = active[i];
      final pts = thinned(stepped ? s.points : withGaps(s.points));
      drawn.add(pts);
      // Points between two gaps have no line to show them.
      final alone = {
        for (var k = 0; k < pts.length; k++)
          if (pts[k] case final p?)
            if ((k == 0 || pts[k - 1] == null) &&
                (k == pts.length - 1 || pts[k + 1] == null))
              x(p),
      };
      bars.add(
        LineChartBarData(
          spots: [
            for (final p in pts)
              p == null ? FlSpot.nullSpot : FlSpot(x(p), y(i, p.value)),
          ],
          isStepLineChart: stepped,
          color: s.color,
          barWidth: 2,
          dotData: FlDotData(
            checkToShowDot: (spot, _) =>
                (s.points.length <= 40 && active.length == 1) ||
                alone.contains(spot.x),
          ),
          belowBarData: BarAreaData(
            show: active.length == 1,
            color: s.color.withValues(alpha: 0.08),
          ),
        ),
      );
    }

    var minY = normalize ? 0.0 : ranges.map((r) => r.$1).reduce(min);
    var maxY = normalize ? 100.0 : ranges.map((r) => r.$2).reduce(max);
    if (minY == maxY) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.08;
    final maxX = max(active.map((s) => x(s.points.last)).reduce(max), 1.0);
    final labelStyle = theme.textTheme.labelSmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );

    final all = active.first.points;
    return Semantics(
      label: l10n.chartFromToLatestLowestHighest(
        Fmt.time(all.first.time, millis: false),
        Fmt.time(all.last.time, millis: false),
        Fmt.number(all.last.value),
        Fmt.number(ranges.first.$1),
        Fmt.number(ranges.first.$2),
      ),
      child: ExcludeSemantics(
        child: LineChart(
          LineChartData(
            minY: minY - pad,
            maxY: maxY + pad,
            minX: 0,
            maxX: maxX,
            clipData: const FlClipData.all(),
            gridData: FlGridData(
              drawVerticalLine: false,
              getDrawingHorizontalLine: (_) => FlLine(
                color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                strokeWidth: 0.8,
              ),
            ),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 44,
                  getTitlesWidget: (v, meta) {
                    if (v == meta.min || v == meta.max) {
                      return const SizedBox.shrink();
                    }
                    return SideTitleWidget(
                      meta: meta,
                      child: Text(
                        normalize ? '${v.round()}%' : Fmt.number(v),
                        style: labelStyle,
                      ),
                    );
                  },
                ),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  reservedSize: 24,
                  interval: maxX / 3,
                  getTitlesWidget: (v, meta) {
                    final t = DateTime.fromMillisecondsSinceEpoch(
                      (t0 + v * 1000).round(),
                    );
                    return SideTitleWidget(
                      meta: meta,
                      // The last one would stick out of the screen.
                      fitInside: SideTitleFitInsideData.fromTitleMeta(
                        meta,
                        distanceFromEdge: 0,
                      ),
                      child: Text(
                        maxX > 20 * 3600
                            ? '${t.day}.${t.month}. ${Fmt.time(t, millis: false).substring(0, 5)}'
                            : Fmt.time(t, millis: false),
                        style: labelStyle,
                      ),
                    );
                  },
                ),
              ),
            ),
            lineTouchData: LineTouchData(
              touchTooltipData: LineTouchTooltipData(
                getTooltipColor: (_) => theme.colorScheme.inverseSurface,
                fitInsideHorizontally: true,
                fitInsideVertically: true,
                getTooltipItems: (spots) => [
                  for (final s in spots)
                    () {
                      final ser = active[s.barIndex];
                      final real = drawn[s.barIndex][s.spotIndex]!.value;
                      final time = Fmt.time(
                        drawn[s.barIndex][s.spotIndex]!.time,
                      );
                      return LineTooltipItem(
                        ser.label.isEmpty ? '' : '● ',
                        TextStyle(color: ser.color),
                        children: [
                          TextSpan(
                            text:
                                '${ser.label.isEmpty ? '' : '${ser.label}: '}${Fmt.number(real)}\n',
                            style: TextStyle(
                              color: theme.colorScheme.onInverseSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (s == spots.last)
                            TextSpan(
                              text: time,
                              style: TextStyle(
                                color: theme.colorScheme.onInverseSurface,
                                fontWeight: FontWeight.w400,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      );
                    }(),
                ],
              ),
            ),
            lineBarsData: bars,
          ),
          duration: Duration.zero,
        ),
      ),
    );
  }
}
