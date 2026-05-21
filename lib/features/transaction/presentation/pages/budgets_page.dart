import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/budget_bloc.dart';
import '../bloc/budget_event.dart';
import '../bloc/transaction_bloc.dart';
import '../widgets/interactive_budget_gauge.dart';
import '../widgets/budget_category_widgets.dart';

class BudgetsPage extends StatefulWidget {
  const BudgetsPage({super.key});

  @override
  State<BudgetsPage> createState() => _BudgetsPageState();
}

class _BudgetsPageState extends State<BudgetsPage> {
  static const List<String> _categories = [
    'Food',
    'Bills',
    'Entertainment',
    'Shopping',
    'Travel',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<BudgetBloc>().add(const LoadBudgetLimitEvent('All'));
      for (final cat in _categories) {
        context.read<BudgetBloc>().add(LoadBudgetLimitEvent(cat));
      }
    });
  }

  void _openCategorySheet(
    BuildContext context,
    String category,
    double spend,
    double limit,
    Map<String, double> categorySpends,
  ) {
    final budgetState = context.read<BudgetBloc>().state;
    final maxBudget = budgetState.budget?.categoryLimit ?? 2000.0;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.transparent,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: context.read<BudgetBloc>(),
        child: CategoryBudgetSheet(
          category: category,
          currentSpend: spend,
          currentLimit: limit,
          maxBudget: maxBudget,
          allCategories: _categories,
          categorySpends: categorySpends,
          budgetState: budgetState,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final txState     = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetBloc>().state;
    final maxBudget   = budgetState.budget?.categoryLimit ?? 2000.0;

    final now   = DateTime.now();
    final month = txState.transactions
        .where((t) => t.date.year == now.year && t.date.month == now.month)
        .toList();

    final totalSpend = month
        .where((t) => t.category != 'Deposit')
        .fold(0.0, (s, t) => s + t.amount);

    final categorySpends = {
      for (final cat in _categories)
        cat: month
            .where((t) => t.category == cat)
            .fold(0.0, (s, t) => s + t.amount),
    };

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Budgets',
              style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.white, fontSize: 24),
            ),
            Text(
              'Budget Allocation for ${DateFormat('MMMM yyyy').format(now)}',
              style: TextStyle(color: AppColors.grey400, fontSize: 13, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        backgroundColor: AppColors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Overall budget gauge
            Container(
              height: 240,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.grey800),
              ),
              child: InteractiveBudgetGauge(
                currentSpending: totalSpend,
                maxBudget: maxBudget,
                onLimitChanged: (newLimit) => context.read<BudgetBloc>().add(
                  UpdateBudgetLimitEvent(
                    category: 'All',
                    newLimit: newLimit,
                    categorySpends: categorySpends,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Section header
            Text(
              'CATEGORY SPENDING BREAKDOWN',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                color: AppColors.grey500,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 16),

            // Category cards
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _categories.length,
              separatorBuilder: (context, index) => const SizedBox(height: 14),
              itemBuilder: (context, index) {
                final cat   = _categories[index];
                final spend = categorySpends[cat] ?? 0.0;
                final limit = budgetState.categoryBudgets[cat]?.categoryLimit ??
                    (maxBudget / _categories.length);

                return BudgetCategoryCard(
                  category: cat,
                  spend: spend,
                  limit: limit,
                  onTap: () => _openCategorySheet(
                    context,
                    cat,
                    spend,
                    limit,
                    categorySpends,
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
