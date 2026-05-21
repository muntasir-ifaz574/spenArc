import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';

class BudgetShaderBackground extends StatefulWidget {
  final double spentPercentage;
  final Widget child;

  const BudgetShaderBackground({
    super.key,
    required this.spentPercentage,
    required this.child,
  });

  @override
  State<BudgetShaderBackground> createState() => _BudgetShaderBackgroundState();
}

class _BudgetShaderBackgroundState extends State<BudgetShaderBackground>
    with SingleTickerProviderStateMixin {
  FragmentProgram? _program;
  bool _loading = true;
  late AnimationController _timeController;

  @override
  void initState() {
    super.initState();
    _timeController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
    _loadShader();
  }

  Future<void> _loadShader() async {
    try {
      final program = await FragmentProgram.fromAsset(
        'assets/shaders/budget_warning.frag',
      );
      if (mounted) {
        setState(() {
          _program = program;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error compiling/loading fragment shader: $e');
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _timeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading || _program == null) {
      return Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.center,
            radius: 1.2,
            colors: widget.spentPercentage >= 1.0
                ? const [
                    AppColors.crimsonFallback,
                    AppColors.scaffoldBg,
                  ]
                : const [
                    AppColors.blueFallback,
                    AppColors.scaffoldBg,
                  ],
          ),
        ),
        child: widget.child,
      );
    }

    return AnimatedBuilder(
      animation: _timeController,
      builder: (context, child) {
        final timeValue = _timeController.value * 2 * 3.14159265;

        return CustomPaint(
          painter: _BudgetShaderPainter(
            shader: _program!.fragmentShader(),
            time: timeValue,
            spentPercentage: widget.spentPercentage,
          ),
          child: widget.child,
        );
      },
    );
  }
}

class _BudgetShaderPainter extends CustomPainter {
  final FragmentShader shader;
  final double time;
  final double spentPercentage;

  _BudgetShaderPainter({
    required this.shader,
    required this.time,
    required this.spentPercentage,
  });

  @override
  void paint(Canvas canvas, Size size) {
    shader.setFloat(0, size.width);
    shader.setFloat(1, size.height);
    shader.setFloat(2, time);
    shader.setFloat(3, spentPercentage);

    final paint = Paint()..shader = shader;
    canvas.drawRect(Offset.zero & size, paint);
  }

  @override
  bool shouldRepaint(covariant _BudgetShaderPainter oldDelegate) {
    return oldDelegate.time != time ||
        oldDelegate.spentPercentage != spentPercentage;
  }
}
