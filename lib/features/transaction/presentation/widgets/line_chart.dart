import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'line_chart_painter.dart';

class LineChart extends StatefulWidget {
  final List<double> dataPoints;
  final List<String> labels;

  const LineChart({
    super.key,
    required this.dataPoints,
    required this.labels,
  });

  @override
  State<LineChart> createState() => _LineChartState();
}

class _LineChartState extends State<LineChart> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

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
  void didUpdateWidget(covariant LineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.dataPoints.length != widget.dataPoints.length ||
        _pointsChanged(oldWidget.dataPoints, widget.dataPoints)) {
      _controller.reset();
      _controller.forward();
    }
  }

  bool _pointsChanged(List<double> listA, List<double> listB) {
    if (listA.length != listB.length) return true;
    for (int i = 0; i < listA.length; i++) {
      if (listA[i] != listB[i]) return true;
    }
    return false;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.dataPoints.isEmpty) {
      return Center(
        child: Text(
          'No sufficient records yet.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppColors.grey500,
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
                    color: AppColors.grey400,
                    fontWeight: FontWeight.bold,
                  ),
            ),
            Text(
              'Min: \$${minVal.toStringAsFixed(0)}',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.grey400,
                    fontWeight: FontWeight.bold,
                  ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Expanded(
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: LineChartPainter(
                    dataPoints: widget.dataPoints,
                    labels: widget.labels,
                    animationValue: _animation.value,
                    gridColor: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.3),
                    curveColor: Theme.of(context).colorScheme.primary,
                    areaGradient: [
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.35),
                      Theme.of(context).colorScheme.primary.withValues(alpha: 0.0),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: widget.labels.map((lbl) {
            return Text(
              lbl,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.grey500,
                    fontWeight: FontWeight.w600,
                  ),
            );
          }).toList(),
        ),
      ],
    );
  }
}
