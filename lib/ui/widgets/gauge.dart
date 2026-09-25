import 'dart:math';

import 'package:flutter/material.dart';

/// A 240° dial showing [value] between [min] and [max].
class Gauge extends StatelessWidget {
  const Gauge({
    super.key,
    required this.value,
    required this.min,
    required this.max,
    this.color,
    this.label,
  });

  final double? value;
  final double min;
  final double max;
  final Color? color;

  /// Text in the centre (defaults to the value).
  final String? label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return CustomPaint(
      painter: _GaugePainter(
        fraction: value == null || max <= min
            ? null
            : ((value! - min) / (max - min)).clamp(0.0, 1.0),
        color: c,
        track: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              label ?? '—',
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({
    required this.fraction,
    required this.color,
    required this.track,
  });

  final double? fraction;
  final Color color;
  final Color track;

  static const _start = pi * 5 / 6; // 150°
  static const _sweep = pi * 4 / 3; // 240°

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.shortestSide * 0.1;
    final r = size.shortestSide / 2 - stroke / 2;
    final rect = Rect.fromCircle(center: size.center(Offset.zero), radius: r);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(rect, _start, _sweep, false, base..color = track);
    final f = fraction;
    if (f != null && f > 0) {
      canvas.drawArc(rect, _start, _sweep * f, false, base..color = color);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.fraction != fraction || old.color != color || old.track != track;
}
