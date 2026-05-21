import 'package:flutter/material.dart';
import 'bezier_trend_chart_painter.dart';

class InteractiveBezierTrendChart extends StatefulWidget {
  final List<double> dataPoints;
  final List<String> labels;

  const InteractiveBezierTrendChart({
    super.key,
    required this.dataPoints,
    required this.labels,
  });

  @override
  State<InteractiveBezierTrendChart> createState() => _InteractiveBezierTrendChartState();
}

class _InteractiveBezierTrendChartState extends State<InteractiveBezierTrendChart> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  double? _touchX;
  double? _touchY;
  double? _interpolatedAmount;
  String? _interpolatedLabel;
  bool _isHovering = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOutCubic,
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant InteractiveBezierTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataPoints.length != widget.dataPoints.length ||
        _pointsChanged(oldWidget.dataPoints, widget.dataPoints)) {
      _controller.reset();
      _controller.forward();
      _resetTouchState();
    }
  }

  bool _pointsChanged(List<double> listA, List<double> listB) {
    if (listA.length != listB.length) return true;
    for (int i = 0; i < listA.length; i++) {
      if (listA[i] != listB[i]) return true;
    }
    return false;
  }

  void _resetTouchState() {
    setState(() {
      _touchX = null;
      _touchY = null;
      _interpolatedAmount = null;
      _interpolatedLabel = null;
      _isHovering = false;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleTouch(Offset localPosition, Size size) {
    if (widget.dataPoints.length < 2) return;

    final width = size.width;
    final height = size.height;
    final paddingBottom = 20.0;
    final paddingTop = 15.0;
    final chartHeight = height - paddingBottom - paddingTop;

    final maxVal = widget.dataPoints.reduce((a, b) => a > b ? a : b);
    final minVal = widget.dataPoints.reduce((a, b) => a < b ? a : b);
    final range = maxVal - minVal == 0 ? 1.0 : maxVal - minVal;

    final double stepX = width / (widget.dataPoints.length - 1);

    final double tx = localPosition.dx.clamp(0.0, width);

    final int segmentIndex = (tx / stepX).floor().clamp(0, widget.dataPoints.length - 2);

    final double x0 = stepX * segmentIndex;
    final double normalizedY0 = (widget.dataPoints[segmentIndex] - minVal) / range;
    final double y0 = height - paddingBottom - (normalizedY0 * chartHeight * _animation.value);

    final double x3 = stepX * (segmentIndex + 1);
    final double normalizedY3 = (widget.dataPoints[segmentIndex + 1] - minVal) / range;
    final double y3 = height - paddingBottom - (normalizedY3 * chartHeight * _animation.value);

    final double x1 = x0 + (x3 - x0) / 2;
    final double y1 = y0;

    final double x2 = x0 + (x3 - x0) / 2;
    final double y2 = y3;

    double tMin = 0.0;
    double tMax = 1.0;
    double t = 0.5;

    for (int i = 0; i < 15; i++) {
      final double xt = (1 - t) * (1 - t) * (1 - t) * x0 +
          3 * (1 - t) * (1 - t) * t * x1 +
          3 * (1 - t) * t * t * x2 +
          t * t * t * x3;

      if ((xt - tx).abs() < 0.1) break;
      if (xt < tx) {
        tMin = t;
      } else {
        tMax = t;
      }
      t = (tMin + tMax) / 2;
    }

    final double computedY = (1 - t) * (1 - t) * (1 - t) * y0 +
        3 * (1 - t) * (1 - t) * t * y1 +
        3 * (1 - t) * t * t * y2 +
        t * t * t * y3;

    final double computedAmount = minVal + ((height - paddingBottom - computedY) / chartHeight) * range;
    final int labelIndex = (tx / stepX).round().clamp(0, widget.labels.length - 1);
    final String computedLabel = widget.labels[labelIndex];

    setState(() {
      _touchX = tx;
      _touchY = computedY;
      _interpolatedAmount = computedAmount;
      _interpolatedLabel = computedLabel;
      _isHovering = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dataPoints.isEmpty) {
      return Center(
        child: Text(
          'No sufficient records yet.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.grey.shade500,
              ),
        ),
      );
    }

    final double maxVal = widget.dataPoints.reduce((a, b) => a > b ? a : b);
    final double minVal = widget.dataPoints.reduce((a, b) => a < b ? a : b);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Max: \$${maxVal.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              'Min: \$${minVal.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.grey.shade400,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);

              return GestureDetector(
                onPanStart: (details) => _handleTouch(details.localPosition, size),
                onPanUpdate: (details) => _handleTouch(details.localPosition, size),
                onPanEnd: (_) => _resetTouchState(),
                child: RepaintBoundary(
                  child: AnimatedBuilder(
                    animation: _animation,
                    builder: (context, child) {
                      return CustomPaint(
                        size: Size.infinite,
                        painter: BezierTrendChartPainter(
                          dataPoints: widget.dataPoints,
                          labels: widget.labels,
                          animationValue: _animation.value,
                           gridColor: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
                          curveColor: Theme.of(context).colorScheme.primary,
                          areaGradient: [
                            Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
                            Theme.of(context).colorScheme.primary.withValues(alpha: 0.0),
                          ],
                          activeTouchX: _isHovering ? _touchX : null,
                          activeTouchY: _isHovering ? _touchY : null,
                          activeAmount: _isHovering ? _interpolatedAmount : null,
                          activeLabel: _isHovering ? _interpolatedLabel : null,
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: widget.labels.map((lbl) {
            return Text(
              lbl,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w600,
                  ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
