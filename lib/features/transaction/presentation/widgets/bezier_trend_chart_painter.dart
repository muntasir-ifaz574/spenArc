import 'package:flutter/material.dart';

class BezierTrendChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final List<String> labels;
  final double animationValue;
  final Color gridColor;
  final Color curveColor;
  final List<Color> areaGradient;

  final double? activeTouchX;
  final double? activeTouchY;
  final double? activeAmount;
  final String? activeLabel;

  const BezierTrendChartPainter({
    required this.dataPoints,
    required this.labels,
    required this.animationValue,
    required this.gridColor,
    required this.curveColor,
    required this.areaGradient,
    this.activeTouchX,
    this.activeTouchY,
    this.activeAmount,
    this.activeLabel,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (dataPoints.isEmpty) return;

    final width = size.width;
    final height = size.height;
    final paddingBottom = 20.0;
    final paddingTop = 15.0;
    final chartHeight = height - paddingBottom - paddingTop;

    final maxVal = dataPoints.reduce((a, b) => a > b ? a : b);
    final minVal = dataPoints.reduce((a, b) => a < b ? a : b);
    final range = maxVal - minVal == 0 ? 1.0 : maxVal - minVal;

    final double stepX = width / (dataPoints.length - 1);

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    for (int i = 0; i < 3; i++) {
      final y = paddingTop + (chartHeight / 2) * i;
      canvas.drawLine(Offset(0, y), Offset(width, y), gridPaint);
    }

    final points = <Offset>[];
    for (int i = 0; i < dataPoints.length; i++) {
      final x = stepX * i;
      final normalizedY = (dataPoints[i] - minVal) / range;
      final y = height - paddingBottom - (normalizedY * chartHeight * animationValue);
      points.add(Offset(x, y));
    }

    final path = Path();
    final areaPath = Path();

    path.moveTo(points[0].dx, points[0].dy);
    areaPath.moveTo(points[0].dx, height - paddingBottom);
    areaPath.lineTo(points[0].dx, points[0].dy);

    for (int i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final controlPoint1 = Offset(current.dx + (next.dx - current.dx) / 2, current.dy);
      final controlPoint2 = Offset(current.dx + (next.dx - current.dx) / 2, next.dy);

      path.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        next.dx, next.dy,
      );
    }

    for (int i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final controlPoint1 = Offset(current.dx + (next.dx - current.dx) / 2, current.dy);
      final controlPoint2 = Offset(current.dx + (next.dx - current.dx) / 2, next.dy);
      areaPath.cubicTo(
        controlPoint1.dx, controlPoint1.dy,
        controlPoint2.dx, controlPoint2.dy,
        next.dx, next.dy,
      );
    }
    areaPath.lineTo(points.last.dx, height - paddingBottom);
    areaPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: areaGradient,
      ).createShader(Rect.fromLTWH(0, paddingTop, width, chartHeight))
      ..style = PaintingStyle.fill;

    canvas.drawPath(areaPath, fillPaint);

    final curvePaint = Paint()
      ..color = curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, curvePaint);

    final dotPaint = Paint()
      ..color = curveColor
      ..style = PaintingStyle.fill;
    final dotOutline = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    for (final p in points) {
      canvas.drawCircle(p, 5.0, dotOutline);
      canvas.drawCircle(p, 3.0, dotPaint);
    }

    if (activeTouchX != null && activeTouchY != null && activeAmount != null) {
      final indicatorPaint = Paint()
        ..color = curveColor.withValues(alpha: 0.4)
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;
      canvas.drawLine(
        Offset(activeTouchX!, paddingTop),
        Offset(activeTouchX!, height - paddingBottom),
        indicatorPaint,
      );

      canvas.drawCircle(Offset(activeTouchX!, activeTouchY!), 7.0, dotOutline);
      canvas.drawCircle(Offset(activeTouchX!, activeTouchY!), 5.0, dotPaint);

      final tooltipText = "\$${activeAmount!.toStringAsFixed(0)}";
      final labelText = activeLabel ?? "";

      final textSpan = TextSpan(
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          fontFamily: 'Inter',
        ),
        text: "$labelText: $tooltipText",
      );
      final textPainter = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();

      final bubbleWidth = textPainter.width + 16;
      final bubbleHeight = textPainter.height + 10;
      final bubbleX = (activeTouchX! - bubbleWidth / 2).clamp(4.0, width - bubbleWidth - 4.0);
      final bubbleY = (activeTouchY! - bubbleHeight - 12).clamp(4.0, height - bubbleHeight - 4.0);

      final tooltipRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bubbleX, bubbleY, bubbleWidth, bubbleHeight),
        const Radius.circular(8),
      );

      final bubblePaint = Paint()
        ..color = const Color(0xFF1E293B).withValues(alpha: 0.95)
        ..style = PaintingStyle.fill;
      final bubbleBorder = Paint()
        ..color = curveColor.withValues(alpha: 0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      canvas.drawRRect(tooltipRect, bubblePaint);
      canvas.drawRRect(tooltipRect, bubbleBorder);

      textPainter.paint(
        canvas,
        Offset(bubbleX + 8, bubbleY + 5),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BezierTrendChartPainter oldDelegate) {
    if (oldDelegate.animationValue != animationValue ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.curveColor != curveColor ||
        oldDelegate.dataPoints.length != dataPoints.length ||
        oldDelegate.labels.length != labels.length ||
        oldDelegate.activeTouchX != activeTouchX ||
        oldDelegate.activeTouchY != activeTouchY ||
        oldDelegate.activeAmount != activeAmount ||
        oldDelegate.activeLabel != activeLabel) {
      return true;
    }
    for (int i = 0; i < dataPoints.length; i++) {
      if (oldDelegate.dataPoints[i] != dataPoints[i]) return true;
    }
    for (int i = 0; i < labels.length; i++) {
      if (oldDelegate.labels[i] != labels[i]) return true;
    }
    return false;
  }
}
