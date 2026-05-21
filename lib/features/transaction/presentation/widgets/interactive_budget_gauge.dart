import 'dart:math';
import 'package:flutter/material.dart';
import 'budget_gauge_painter.dart';

class InteractiveBudgetGauge extends StatefulWidget {
  final double currentSpending;
  final double maxBudget;
  final ValueChanged<double> onLimitChanged;

  const InteractiveBudgetGauge({
    super.key,
    required this.currentSpending,
    required this.maxBudget,
    required this.onLimitChanged,
  });

  @override
  State<InteractiveBudgetGauge> createState() => _InteractiveBudgetGaugeState();
}

class _InteractiveBudgetGaugeState extends State<InteractiveBudgetGauge>
    with TickerProviderStateMixin {
  late double _localLimit;
  bool _isDragging = false;
  double _dragMaxLimit = 5000.0;

  late AnimationController _springController;
  Animation<double>? _springAnimation;
  double _springStartValue = 0.0;

  @override
  void initState() {
    super.initState();
    _localLimit = widget.maxBudget > 0 ? widget.maxBudget : 2000.0;
    _springController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
  }

  @override
  void didUpdateWidget(covariant InteractiveBudgetGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_isDragging &&
        widget.maxBudget != oldWidget.maxBudget &&
        !_springController.isAnimating) {
      setState(() {
        _localLimit = widget.maxBudget;
      });
    }
  }

  @override
  void dispose() {
    _springController.removeListener(_springListener);
    _springController.dispose();
    super.dispose();
  }

  void _handleDrag(Offset localPosition, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final dx = localPosition.dx - center.dx;
    final dy = localPosition.dy - center.dy;

    double angle = atan2(dy, dx);
    if (angle < 0) {
      angle += 2 * pi;
    }

    const double startAngle = 140 * pi / 180;
    const double sweepAngle = 260 * pi / 180;

    double relativeAngle = angle - startAngle;
    while (relativeAngle < 0) {
      relativeAngle += 2 * pi;
    }

    double progress;
    if (relativeAngle > sweepAngle) {
      final gap = 2 * pi - sweepAngle;
      if (relativeAngle < sweepAngle + gap / 2) {
        progress = 1.0;
      } else {
        progress = 0.0;
      }
    } else {
      progress = relativeAngle / sweepAngle;
    }

    final double computedLimit = (100.0 + progress * (_dragMaxLimit - 100.0))
        .roundToDouble();

    setState(() {
      _localLimit = computedLimit;
    });
  }

  void _onDragStart() {
    _springController.stop();
    _springController.removeListener(_springListener);
    setState(() {
      _isDragging = true;
      _dragMaxLimit = max(_localLimit, 5000.0);
    });
  }

  void _onDragEnd() {
    setState(() {
      _isDragging = false;
    });

    final double targetLimit = (_localLimit / 100.0).roundToDouble() * 100.0;

    _springStartValue = _localLimit;
    _springAnimation = Tween<double>(begin: _springStartValue, end: targetLimit)
        .animate(
          CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
        );

    _springController.reset();
    _springController.addListener(_springListener);
    _springController.forward();

    widget.onLimitChanged(targetLimit);
  }

  void _springListener() {
    if (_springAnimation != null) {
      setState(() {
        _localLimit = _springAnimation!.value;
      });
    }
  }

  void _updateLimitManually(double newLimit) {
    _springController.stop();
    _springController.removeListener(_springListener);

    _springStartValue = _localLimit;
    _springAnimation = Tween<double>(begin: _springStartValue, end: newLimit)
        .animate(
          CurvedAnimation(parent: _springController, curve: Curves.elasticOut),
        );

    _springController.reset();
    _springController.addListener(_springListener);
    _springController.forward();

    widget.onLimitChanged(newLimit);
  }

  Future<void> _showManualInputDialog() async {
    final TextEditingController controller = TextEditingController(
      text: _localLimit.toStringAsFixed(0),
    );
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return Dialog(
              backgroundColor: Colors.transparent,
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(
                    0xFF1E293B,
                  ), // Premium Dark Slate matching theme surface
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.08),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.4),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(24),
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.edit_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 24,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Edit Budget Target',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                  ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Set a manual target limit for overall budget category.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.grey.shade400,
                        ),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: controller,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        autofocus: true,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                        decoration: InputDecoration(
                          prefixText: '\$ ',
                          prefixStyle: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          filled: true,
                          fillColor: const Color(
                            0xFF0F172A,
                          ), // Dark slate input background
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 16,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(
                              color: Theme.of(context).colorScheme.primary,
                              width: 2,
                            ),
                          ),
                          errorStyle: const TextStyle(
                            color: Colors.redAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter a budget limit';
                          }
                          final parsedValue = double.tryParse(value);
                          if (parsedValue == null) {
                            return 'Please enter a valid number';
                          }
                          if (parsedValue <= 0.0) {
                            return 'Limit must be greater than \$0';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: Text(
                              'Cancel',
                              style: TextStyle(
                                color: Colors.grey.shade400,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton(
                            onPressed: () {
                              if (formKey.currentState?.validate() ?? false) {
                                final double newLimit = double.parse(
                                  controller.text,
                                );
                                Navigator.pop(context);
                                _updateLimitManually(newLimit);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: const Text(
                              'Save Target',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final double limitToUse = _localLimit > 0 ? _localLimit : 1.0;
    final double percentage = (widget.currentSpending / limitToUse).clamp(
      0.0,
      1.0,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'BUDGET TARGET',
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
        ),
        const SizedBox(height: 12),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: 1.0,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final size = Size(constraints.maxWidth, constraints.maxHeight);

                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) => _onDragStart(),
                    onPanUpdate: (details) => _handleDrag(details.localPosition, size),
                    onPanEnd: (_) => _onDragEnd(),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        RepaintBoundary(
                          child: CustomPaint(
                            size: Size.infinite,
                            painter: BudgetGaugePainter(
                              progress: percentage,
                              trackColor: Theme.of(context)
                                  .colorScheme
                                  .surfaceContainerHighest
                                  .withValues(alpha: 0.4),
                              progressGradient: const [
                                Color(0xFF2563EB), // Sleek blue
                                Color(0xFF8B5CF6), // Royal purple
                                Color(0xFFEC4899), // Pink accent
                              ],
                              knobColor: Theme.of(context).colorScheme.primary,
                              strokeWidth: 16.0,
                            ),
                          ),
                        ),

                        Padding(
                          padding: const EdgeInsets.all(
                            44.0,
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    GestureDetector(
                                      onTap: _showManualInputDialog,
                                      child: Text(
                                        '\$${_localLimit.toStringAsFixed(0)}',
                                        style: Theme.of(context).textTheme.displaySmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w900,
                                              color: Colors.white,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Spent: \$${widget.currentSpending.toStringAsFixed(0)}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: Colors.grey.shade400,
                                        fontWeight: FontWeight.w600,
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
                                        ? Colors.red.shade50.withValues(alpha: 0.1)
                                        : Colors.green.shade50.withValues(alpha: 0.1),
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
                                    style: Theme.of(context).textTheme.labelSmall
                                        ?.copyWith(
                                          color: (percentage >= 1.0)
                                              ? Colors.redAccent
                                              : Colors.greenAccent,
                                          fontWeight: FontWeight.bold,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
