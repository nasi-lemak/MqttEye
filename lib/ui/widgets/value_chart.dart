import 'dart:math';

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/formatters.dart';

class ChartPoint {
  const ChartPoint(this.time, this.value);
  final DateTime time;
  final double value;
}

/// Interactive time series chart for numeric topic values.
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
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    if (points.isEmpty) return const SizedBox.shrink();

    final t0 = points.first.time.millisecondsSinceEpoch.toDouble();
    final spots = [
      for (final p in points)
        FlSpot((p.time.millisecondsSinceEpoch - t0) / 1000.0, p.value),
    ];
    var minY = points.map((p) => p.value).reduce(min);
    var maxY = points.map((p) => p.value).reduce(max);
    if (minY == maxY) {
      minY -= 1;
      maxY += 1;
    }
    final pad = (maxY - minY) * 0.08;
    final maxX = max(spots.last.x, 1.0);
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
                  child: Text(Fmt.number(v), style: labelStyle),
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
                LineTooltipItem(
                  '${Fmt.number(s.y)}\n',
                  TextStyle(
                    color: theme.colorScheme.onInverseSurface,
                    fontWeight: FontWeight.w700,
                  ),
                  children: [
                    TextSpan(
                      text: Fmt.time(
                        DateTime.fromMillisecondsSinceEpoch(
                          (t0 + s.x * 1000).round(),
                        ),
                      ),
                      style: TextStyle(
                        color: theme.colorScheme.onInverseSurface,
                        fontWeight: FontWeight.w400,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: !stepped && spots.length < 200,
            preventCurveOverShooting: true,
            isStepLineChart: stepped,
            color: c,
            barWidth: 2,
            dotData: FlDotData(show: spots.length <= 40),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [c.withValues(alpha: 0.3), c.withValues(alpha: 0)],
              ),
            ),
          ),
        ],
      ),
      duration: Duration.zero,
    );
  }
}
