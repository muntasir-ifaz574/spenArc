import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/budget_bloc.dart';
import '../bloc/budget_event.dart';
import '../bloc/budget_state.dart';

({IconData icon, Color color}) categoryMeta(String category) {
  return switch (category) {
    'Food'          => (icon: Icons.restaurant_rounded,    color: AppColors.foodBlue),
    'Bills'         => (icon: Icons.receipt_long_rounded,  color: AppColors.billsAmber),
    'Entertainment' => (icon: Icons.local_play_rounded,    color: AppColors.entertainmentPink),
    'Shopping'      => (icon: Icons.shopping_bag_rounded,  color: AppColors.shoppingGreen),
    'Travel'        => (icon: Icons.flight_takeoff_rounded, color: AppColors.travelPurple),
    _               => (icon: Icons.category_rounded,      color: AppColors.grey),
  };
}


class BudgetCategoryCard extends StatelessWidget {
  final String category;
  final double spend;
  final double limit;
  final VoidCallback onTap;

  const BudgetCategoryCard({
    super.key,
    required this.category,
    required this.spend,
    required this.limit,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final meta = categoryMeta(category);
    final ratio = limit > 0 ? (spend / limit).clamp(0.0, 1.0) : 0.0;

    return Card(
      margin: EdgeInsets.zero,
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: AppColors.grey800),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: meta.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(meta.icon, color: meta.color, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          category,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Tap to set individual limit',
                          style: TextStyle(color: AppColors.grey500, fontSize: 11),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '\$${spend.toStringAsFixed(0)}',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    ' / \$${limit.toStringAsFixed(0)}',
                    style: TextStyle(
                      color: AppColors.grey500,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(100),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 6,
                  backgroundColor: AppColors.grey800,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    ratio >= 1.0 ? AppColors.redAccent : meta.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class CategoryBudgetSheet extends StatefulWidget {
  final String category;
  final double currentSpend;
  final double currentLimit;
  final double maxBudget;
  final List<String> allCategories;
  final Map<String, double> categorySpends;
  final BudgetState budgetState;

  const CategoryBudgetSheet({
    super.key,
    required this.category,
    required this.currentSpend,
    required this.currentLimit,
    required this.maxBudget,
    required this.allCategories,
    required this.categorySpends,
    required this.budgetState,
  });

  @override
  State<CategoryBudgetSheet> createState() => _CategoryBudgetSheetState();
}

class _CategoryBudgetSheetState extends State<CategoryBudgetSheet> {
  late double _selectedLimit;

  List<String> get _otherCategories =>
      widget.allCategories.where((c) => c != widget.category).toList();

  double get _otherCommittedSpend =>
      _otherCategories.fold(0.0, (s, c) => s + (widget.categorySpends[c] ?? 0.0));

  double get _minSliderValue => widget.currentSpend;

  double get _maxSliderValue =>
      (widget.maxBudget - _otherCommittedSpend).clamp(_minSliderValue, widget.maxBudget);

  bool get _isLocked => _maxSliderValue <= _minSliderValue;

  double get _remainingPool =>
      (widget.maxBudget - _selectedLimit).clamp(0.0, widget.maxBudget);

  @override
  void initState() {
    super.initState();
    _selectedLimit = widget.currentLimit.clamp(_minSliderValue, _maxSliderValue);
  }

  Map<String, double> _computeTempLimits() {
    final tempLimits = <String, double>{widget.category: _selectedLimit};

    final remaining = _remainingPool;
    final flex = (remaining - _otherCommittedSpend).clamp(0.0, widget.maxBudget);

    final flexCapacities = <String, double>{};
    double totalFlex = 0.0;
    for (final cat in _otherCategories) {
      final currentVal = widget.budgetState.categoryBudgets[cat]?.categoryLimit ??
          (widget.maxBudget / widget.allCategories.length);
      final sp = widget.categorySpends[cat] ?? 0.0;
      final f = (currentVal - sp).clamp(0.0, double.infinity);
      flexCapacities[cat] = f;
      totalFlex += f;
    }

    if (totalFlex > 0.01) {
      final scale = flex / totalFlex;
      for (final cat in _otherCategories) {
        final sp = widget.categorySpends[cat] ?? 0.0;
        tempLimits[cat] = sp + (flexCapacities[cat] ?? 0.0) * scale;
      }
    } else {
      final equalShare = flex / _otherCategories.length;
      for (final cat in _otherCategories) {
        final sp = widget.categorySpends[cat] ?? 0.0;
        tempLimits[cat] = sp + equalShare;
      }
    }

    double total = widget.allCategories.fold(0.0, (s, c) => s + (tempLimits[c] ?? 0.0));
    final discrepancy = widget.maxBudget - total;
    if (discrepancy.abs() > 0.001) {
      String? largest;
      double maxVal = -1.0;
      for (final cat in _otherCategories) {
        final v = tempLimits[cat] ?? 0.0;
        if (v > maxVal) {
          maxVal = v;
          largest = cat;
        }
      }
      if (largest != null) {
        final sp = widget.categorySpends[largest] ?? 0.0;
        tempLimits[largest] =
            ((tempLimits[largest] ?? 0.0) + discrepancy).clamp(sp, widget.maxBudget);
      }
    }
    return tempLimits;
  }

  void _save(BuildContext context) {
    context.read<BudgetBloc>().add(
      UpdateBudgetLimitEvent(
        category: widget.category,
        newLimit: _selectedLimit,
        categorySpends: widget.categorySpends,
      ),
    );
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.deposit,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Text(
          'Updated ${widget.category} budget limit to \$${_selectedLimit.toStringAsFixed(0)}!',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final meta = categoryMeta(widget.category);
    final ratio = _selectedLimit > 0
        ? (widget.currentSpend / _selectedLimit).clamp(0.0, 1.0)
        : 0.0;
    final isOver = widget.currentSpend > _selectedLimit;
    final tempLimits = _computeTempLimits();

    return Container(
      padding: EdgeInsets.only(
        top: 24,
        left: 24,
        right: 24,
        bottom: MediaQuery.of(context).viewInsets.bottom + 32,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: Color(0xFF334155), width: 1.5)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Handle
          Center(
            child: Container(
              width: 48,
              height: 5,
              decoration: BoxDecoration(
                color: AppColors.grey700,
                borderRadius: BorderRadius.circular(100),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: meta.color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(meta.icon, color: meta.color, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.category} Budget Target',
                      style: const TextStyle(
                        color: AppColors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                    Text(
                      'Scale target; other categories auto-compensate',
                      style: TextStyle(color: AppColors.grey400, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _ValueDisplay(
            selectedLimit: _selectedLimit,
            currentSpend: widget.currentSpend,
            isOver: isOver,
          ),
          const SizedBox(height: 24),

          if (_isLocked)
            _LockedWarning(selectedLimit: _selectedLimit)
          else
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: meta.color,
                inactiveTrackColor: AppColors.grey800,
                thumbColor: AppColors.white,
                overlayColor: meta.color.withValues(alpha: 0.2),
                trackHeight: 6,
              ),
              child: Slider(
                value: _selectedLimit,
                min: _minSliderValue,
                max: _maxSliderValue,
                label: '\$${_selectedLimit.toStringAsFixed(0)}',
                onChanged: (v) => setState(() => _selectedLimit = v.roundToDouble()),
              ),
            ),
          const SizedBox(height: 12),

          ClipRRect(
            borderRadius: BorderRadius.circular(100),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              backgroundColor: AppColors.grey800,
              valueColor: AlwaysStoppedAnimation<Color>(
                isOver ? AppColors.redAccent : meta.color,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${(ratio * 100).toStringAsFixed(0)}% used',
                style: TextStyle(
                  color: isOver ? AppColors.redAccent : AppColors.grey400,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              if (isOver)
                const Text(
                  'Budget Exceeded!',
                  style: TextStyle(
                    color: AppColors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                )
              else
                Text(
                  '\$${(_selectedLimit - widget.currentSpend).clamp(0.0, double.infinity).toStringAsFixed(0)} remaining',
                  style: TextStyle(color: AppColors.grey400, fontSize: 12),
                ),
            ],
          ),
          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            decoration: BoxDecoration(
              color: AppColors.scaffoldBg,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.surface),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Remaining Limit:',
                  style: TextStyle(
                    color: AppColors.grey,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
                Text(
                  '\$${_remainingPool.toStringAsFixed(0)} / \$${widget.maxBudget.toStringAsFixed(0)}',
                  style: TextStyle(
                    color: _remainingPool > 0 ? AppColors.deposit : AppColors.redAccent,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          const Text(
            'OTHER CATEGORIES AUTO-ADJUSTMENT',
            style: TextStyle(
              color: AppColors.grey,
              fontWeight: FontWeight.bold,
              fontSize: 10,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            constraints: const BoxConstraints(maxHeight: 180),
            child: ListView.separated(
              shrinkWrap: true,
              physics: const BouncingScrollPhysics(),
              itemCount: _otherCategories.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final catName = _otherCategories[idx];
                final prevVal = widget.budgetState.categoryBudgets[catName]
                        ?.categoryLimit ??
                    (widget.maxBudget / widget.allCategories.length);
                final nextVal = tempLimits[catName] ?? 0.0;
                final diff = nextVal - prevVal;
                final catMeta = categoryMeta(catName);

                return _AdjustmentRow(
                  category: catName,
                  icon: catMeta.icon,
                  color: catMeta.color,
                  prevVal: prevVal,
                  nextVal: nextVal,
                  diff: diff,
                );
              },
            ),
          ),
          const SizedBox(height: 28),

          Row(
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: const BorderSide(color: Color(0xFF334155)),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _save(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: meta.color,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    'Save Budget',
                    style: TextStyle(color: AppColors.white, fontWeight: FontWeight.bold),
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

class _ValueDisplay extends StatelessWidget {
  final double selectedLimit;
  final double currentSpend;
  final bool isOver;

  const _ValueDisplay({
    required this.selectedLimit,
    required this.currentSpend,
    required this.isOver,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'BUDGET LIMIT',
                style: TextStyle(
                  color: AppColors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$${selectedLimit.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 28,
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                'SPENT SO FAR',
                style: TextStyle(
                  color: AppColors.grey,
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  letterSpacing: 1.2,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '\$${currentSpend.toStringAsFixed(0)}',
                style: TextStyle(
                  color: isOver ? AppColors.redAccent : AppColors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _LockedWarning extends StatelessWidget {
  final double selectedLimit;

  const _LockedWarning({required this.selectedLimit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.amber.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.amber.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.lock_rounded, color: Colors.amber, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'This budget limit is locked at \$${selectedLimit.toStringAsFixed(0)} '
              'because the entire remaining budget pool is committed to other categories.',
              style: TextStyle(
                color: Colors.amber.shade200,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustmentRow extends StatelessWidget {
  final String category;
  final IconData icon;
  final Color color;
  final double prevVal;
  final double nextVal;
  final double diff;

  const _AdjustmentRow({
    required this.category,
    required this.icon,
    required this.color,
    required this.prevVal,
    required this.nextVal,
    required this.diff,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.scaffoldBg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.surface),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              category,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            '\$${prevVal.toStringAsFixed(0)}',
            style: TextStyle(
              color: AppColors.grey500,
              fontSize: 12,
              decoration: TextDecoration.lineThrough,
            ),
          ),
          const SizedBox(width: 6),
          const Icon(Icons.arrow_forward_rounded, color: AppColors.grey, size: 12),
          const SizedBox(width: 6),
          Text(
            '\$${nextVal.toStringAsFixed(0)}',
            style: const TextStyle(
              color: AppColors.white,
              fontSize: 13,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(width: 8),
          if (diff.abs() > 0.1)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: diff > 0
                    ? AppColors.deposit.withValues(alpha: 0.1)
                    : AppColors.redAccent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                diff > 0 ? '+${diff.toStringAsFixed(0)}' : diff.toStringAsFixed(0),
                style: TextStyle(
                  color: diff > 0 ? AppColors.deposit : AppColors.redAccent,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            )
          else
            Text('--', style: TextStyle(color: AppColors.grey600, fontSize: 11)),
        ],
      ),
    );
  }
}
