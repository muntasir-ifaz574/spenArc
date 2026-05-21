import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/responsive_layout_extensions.dart';
import '../../domain/entities/transaction.dart';
import '../bloc/budget_bloc.dart';
import '../bloc/budget_event.dart';
import '../bloc/budget_state.dart';
import '../bloc/transaction_bloc.dart';
import '../bloc/transaction_event.dart';
import '../bloc/transaction_state.dart';
import '../bloc/trend_bloc.dart';
import '../bloc/trend_event.dart';
import '../bloc/trend_state.dart';
import '../widgets/add_transaction_sheet.dart';
import '../widgets/dashboard_balance_card.dart';
import '../widgets/dashboard_transactions_list.dart';
import '../widgets/dashboard_trend_card.dart';
import '../widgets/transaction_list_tile.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  void _showErrorSnackBar(BuildContext context, String message) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppColors.redAccent,
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.all(16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: AppColors.white),
            const SizedBox(width: 12),
            Expanded(
              child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
          ],
        ),
      ),
    );
  }

  static void showAddSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<TransactionBloc>(),
        child: AddTransactionSheet(
          onAdd: (newTx) =>
              context.read<TransactionBloc>().add(AddTransactionEvent(newTx)),
        ),
      ),
    );
  }

  static void showEditSheet(BuildContext context, Transaction tx) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => BlocProvider.value(
        value: context.read<TransactionBloc>(),
        child: AddTransactionSheet(
          transaction: tx,
          onAdd: (updatedTx) =>
              context.read<TransactionBloc>().add(AddTransactionEvent(updatedTx)),
        ),
      ),
    );
  }


  @override
  Widget build(BuildContext context) {
    context.read<TransactionBloc>().add(const LoadTransactionsEvent());

    return Scaffold(
      backgroundColor: AppColors.scaffoldBg,
      appBar: _buildAppBar(context),
      body: MultiBlocListener(
        listeners: [
          BlocListener<TransactionBloc, TransactionState>(
            listener: (context, state) {
              if (state is TransactionActionFailure) {
                _showErrorSnackBar(context, state.errorMessage ?? 'An error occurred.');
              } else if (state is TransactionLoaded) {
                final ts = context.read<TrendBloc>().state;
                context.read<TrendBloc>().add(
                  SwitchTimeframeEvent(ts is TrendLoaded ? ts.timeframe : 'weekly'),
                );
              }
            },
          ),
          BlocListener<BudgetBloc, BudgetState>(
            listener: (context, state) {
              if (state is BudgetActionFailure) {
                _showErrorSnackBar(context, state.errorMessage);
              }
            },
          ),
        ],
        child: Builder(builder: _buildBody),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showAddSheet(context),
        backgroundColor: Theme.of(context).colorScheme.primary,
        elevation: 6,
        child: const Icon(Icons.add, color: AppColors.white),
      ),
    );
  }

  AppBar _buildAppBar(BuildContext context) => AppBar(
    title: const Text(
      'SpendArc',
      style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.white, fontSize: 24),
    ),
    backgroundColor: AppColors.transparent,
    elevation: 0,
    centerTitle: false,
    actions: [
      IconButton(
        icon: const Icon(Icons.sync, color: Colors.white70),
        onPressed: () {
          context.read<TransactionBloc>().add(const LoadTransactionsEvent());
          context.read<BudgetBloc>().add(const LoadBudgetLimitEvent('All'));
          final ts = context.read<TrendBloc>().state;
          context.read<TrendBloc>().add(
            SwitchTimeframeEvent(ts is TrendLoaded ? ts.timeframe : 'weekly'),
          );
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Syncing offline data and limits...'),
            duration: Duration(milliseconds: 800),
          ));
        },
      ),
    ],
  );

  Widget _buildBody(BuildContext context) {
    final txState     = context.watch<TransactionBloc>().state;
    final budgetState = context.watch<BudgetBloc>().state;
    final trendState  = context.watch<TrendBloc>().state;

    final totalDeposit = txState.transactions
        .where((t) => t.category == 'Deposit')
        .fold(0.0, (s, t) => s + t.amount);
    final totalSpend = txState.transactions
        .where((t) => t.category != 'Deposit')
        .fold(0.0, (s, t) => s + t.amount);
    final maxBudget      = budgetState.budget?.categoryLimit ?? 2000.0;
    final targetSpendPct = maxBudget > 0 ? (totalSpend / maxBudget) * 100 : 0.0;

    void onTimeframeChanged(String tf) =>
        context.read<TrendBloc>().add(SwitchTimeframeEvent(tf));

    final balanceCard = DashboardBalanceCard(
      totalDeposit: totalDeposit,
      totalSpend: totalSpend,
      availableBalance: totalDeposit - totalSpend,
      targetSpendPercentage: targetSpendPct,
    );
    final trendCard = DashboardTrendCard(
      trendState: trendState,
      onTimeframeChanged: onTimeframeChanged,
    );

    return context.isCompact
        ? _CompactLayout(
            balanceCard: balanceCard,
            trendCard: trendCard,
            txState: txState,
          )
        : _ExpandedLayout(
            balanceCard: balanceCard,
            trendCard: trendCard,
            txList: DashboardTransactionsList(transactionState: txState),
          );
  }
}

class _CompactLayout extends StatelessWidget {
  final Widget balanceCard;
  final Widget trendCard;
  final TransactionState txState;

  const _CompactLayout({
    required this.balanceCard,
    required this.trendCard,
    required this.txState,
  });

  @override
  Widget build(BuildContext context) {
    final transactions = txState.transactions;
    final displayCount = transactions.length > 5 ? 5 : transactions.length;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: balanceCard,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: trendCard,
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(left: 20, right: 20, top: 20, bottom: 10),
            child: Text(
              'Recent Transactions',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w800,
                fontSize: 18,
              ),
            ),
          ),
        ),
        if (transactions.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt, size: 64, color: AppColors.grey700),
                  const SizedBox(height: 12),
                  Text(
                    'No transactions documented yet.',
                    style: TextStyle(color: AppColors.grey500, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap the floating action button to add one.',
                    style: TextStyle(color: AppColors.grey600, fontSize: 13),
                  ),
                ],
              ),
            ),
          )
        else
          SliverPadding(
            padding: const EdgeInsets.only(left: 20, right: 20, bottom: 50),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final tx = transactions[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TransactionListTile(
                      transaction: tx,
                      onDelete: () => context
                          .read<TransactionBloc>()
                          .add(DeleteTransactionEvent(tx.id)),
                      onTap: () => DashboardPage.showEditSheet(context, tx),
                    ),
                  );
                },
                childCount: displayCount,
              ),
            ),
          ),
      ],
    );
  }
}

class _ExpandedLayout extends StatelessWidget {
  final Widget balanceCard;
  final Widget trendCard;
  final Widget txList;

  const _ExpandedLayout({
    required this.balanceCard,
    required this.trendCard,
    required this.txList,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 5,
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [trendCard, const SizedBox(height: 20), balanceCard],
            ),
          ),
        ),
        Expanded(
          flex: 4,
          child: Container(
            margin: const EdgeInsets.all(20),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.grey800),
            ),
            child: txList,
          ),
        ),
      ],
    );
  }
}
