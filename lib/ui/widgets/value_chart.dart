import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final active = [
      for (final s in series)
        if (s.points.isNotEmpty)
          ChartSeries(
            label: s.label,
            color: s.color,
            points: downsample(s.points),
          ),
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
    for (var i = 0; i < active.length; i++) {
      final s = active[i];
      final many = s.points.length >= 200;
      bars.add(
        LineChartBarData(
          spots: [for (final p in s.points) FlSpot(x(p), y(i, p.value))],
          isCurved: !stepped && !many,
          preventCurveOverShooting: true,
          isStepLineChart: stepped,
          color: s.color,
          barWidth: 2,
          dotData: FlDotData(show: s.points.length <= 40 && active.length == 1),
          belowBarData: BarAreaData(
            show: active.length == 1,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                s.color.withValues(alpha: 0.3),
                s.color.withValues(alpha: 0),
              ],
            ),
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
      fontSize: 10,
    );

    return LineChart(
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
                if (v == meta.max && v != 0) return const SizedBox.shrink();
                final t = DateTime.fromMillisecondsSinceEpoch(
                  (t0 + v * 1000).round(),
                );
                return SideTitleWidget(
                  meta: meta,
                  child: Text(Fmt.time(t, millis: false), style: labelStyle),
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
                  final real = ser.points[s.spotIndex].value;
                  final time = Fmt.time(ser.points[s.spotIndex].time);
                  return LineTooltipItem(
                    '${ser.label.isEmpty ? '' : '${ser.label}: '}${Fmt.number(real)}\n',
                    TextStyle(color: ser.color, fontWeight: FontWeight.w700),
                    children: [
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
    );
  }
}
