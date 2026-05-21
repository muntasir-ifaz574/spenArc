import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import 'arc_meter_painter.dart';

class ArcMeter extends StatefulWidget {
  final double currentSpending;
  final double maxBudget;

  const ArcMeter({
    super.key,
    required this.currentSpending,
    required this.maxBudget,
  });

  @override
  State<ArcMeter> createState() => _ArcMeterState();
}

class _ArcMeterState extends State<ArcMeter>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.fastOutSlowIn,
    );

    _controller.forward();
  }

  @override
  void didUpdateWidget(covariant ArcMeter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentSpending != widget.currentSpending ||
        oldWidget.maxBudget != widget.maxBudget) {
      _controller.reset();
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double percentage = widget.maxBudget > 0
        ? (widget.currentSpending / widget.maxBudget).clamp(0.0, 1.0)
        : 0.0;

    return AspectRatio(
      aspectRatio: 1.0,
      child: Stack(
        alignment: Alignment.center,
        children: [
          RepaintBoundary(
            child: AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return CustomPaint(
                  size: Size.infinite,
                  painter: ArcMeterPainter(
                    progress: percentage * _animation.value,
                    trackColor: Theme.of(
                      context,
                    ).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    progressGradient: const [
                      AppColors.primary,
                      AppColors.secondary,
                      AppColors.accentPink,
                      AppColors.primary,
                    ],
                    strokeWidth: 16.0,
                  ),
                );
              },
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'BUDGET SPENT',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: AppColors.grey500,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: _animation,
                builder: (context, child) {
                  final animatedSpending =
                      widget.currentSpending * _animation.value;
                  return Text(
                    '\$${animatedSpending.toStringAsFixed(0)}',
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  );
                },
              ),
              const SizedBox(height: 4),
              Text(
                'of \$${widget.maxBudget.toStringAsFixed(0)}',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.grey400,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: (percentage >= 1.0)
                      ? AppColors.red50.withValues(alpha: 0.1)
                      : AppColors.green50.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(100),
                  border: Border.all(
                    color: (percentage >= 1.0)
                        ? Colors.red.withValues(alpha: 0.4)
                        : Colors.green.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  (percentage >= 1.0)
                      ? 'Limit Exceeded'
                      : '${(percentage * 100).toStringAsFixed(0)}% Utilized',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: (percentage >= 1.0)
                        ? AppColors.redAccent
                        : AppColors.greenAccent,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
