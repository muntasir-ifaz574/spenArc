import 'dart:math';
import 'package:flutter/material.dart';

class BudgetGaugePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final List<Color> progressGradient;
  final double strokeWidth;
  final Color knobColor;

  const BudgetGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.progressGradient,
    required this.knobColor,
    this.strokeWidth = 16.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = min(size.width, size.height) / 2 - strokeWidth;

    const double startAngle = 140 * pi / 180;
    const double sweepAngle = 260 * pi / 180;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      trackPaint,
    );

    if (progress > 0) {
      final progressRect = Rect.fromCircle(center: center, radius: radius);
      final activePaint = Paint()
        ..shader = SweepGradient(
          startAngle: startAngle,
          endAngle: startAngle + sweepAngle,
          colors: progressGradient,
          tileMode: TileMode.clamp,
        ).createShader(progressRect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;

      final activeSweepAngle = sweepAngle * progress;

      canvas.drawArc(
        progressRect,
        startAngle,
        activeSweepAngle,
        false,
        activePaint,
      );
    }

    final double endAngle = startAngle + (sweepAngle * progress);
    final Offset knobCenter = Offset(
      center.dx + radius * cos(endAngle),
      center.dy + radius * sin(endAngle),
    );

    final Paint knobGlow = Paint()
      ..color = knobColor.withValues(alpha: 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(knobCenter, strokeWidth * 1.3, knobGlow);

    final Paint knobPaint = Paint()
      ..color = knobColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(knobCenter, strokeWidth * 0.9, knobPaint);

    final Paint knobCore = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(knobCenter, strokeWidth * 0.4, knobCore);
  }

  @override
  bool shouldRepaint(covariant BudgetGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.knobColor != knobColor ||
        oldDelegate.progressGradient != progressGradient;
  }
}
