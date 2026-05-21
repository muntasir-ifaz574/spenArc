import 'package:flutter/material.dart';

class LineChartPainter extends CustomPainter {
  final List<double> dataPoints;
  final List<String> labels;
  final double animationValue;
  final Color gridColor;
  final Color curveColor;
  final List<Color> areaGradient;

  const LineChartPainter({
    required this.dataPoints,
    required this.labels,
    required this.animationValue,
    required this.gridColor,
    required this.curveColor,
    required this.areaGradient,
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
  }

  @override
  bool shouldRepaint(covariant LineChartPainter oldDelegate) {
    if (oldDelegate.animationValue != animationValue ||
        oldDelegate.gridColor != gridColor ||
        oldDelegate.curveColor != curveColor ||
        oldDelegate.dataPoints.length != dataPoints.length ||
        oldDelegate.labels.length != labels.length) {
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
