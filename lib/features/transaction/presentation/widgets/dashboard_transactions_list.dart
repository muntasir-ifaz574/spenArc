import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/transaction.dart';
import '../bloc/transaction_bloc.dart';
import '../bloc/transaction_event.dart';
import '../bloc/transaction_state.dart';
import '../pages/transaction_history_page.dart';
import 'transaction_list_tile.dart';
import 'add_transaction_sheet.dart';

class DashboardTransactionsList extends StatelessWidget {
  final TransactionState transactionState;

  final int maxItems;

  const DashboardTransactionsList({
    super.key,
    required this.transactionState,
    this.maxItems = 5,
  });

  void _openEditSheet(BuildContext context, Transaction transaction) {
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
          transaction: transaction,
          onAdd: (updatedTx) {
            context.read<TransactionBloc>().add(AddTransactionEvent(updatedTx));
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final count = transactionState.transactions.length > maxItems
        ? maxItems
        : transactionState.transactions.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Expanded(
              child: Text(
                'Recent Transactions',
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
                style: TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Row(
              children: [
                if (transactionState is TransactionLoading) ...[
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                GestureDetector(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const TransactionHistoryPage(),
                    ),
                  ),
                  child: Row(
                    children: [
                      Text(
                        'See All',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_right_rounded,
                        color: Theme.of(context).colorScheme.primary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),

        if (transactionState.transactions.isEmpty)
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt, size: 64, color: AppColors.grey700),
                  const SizedBox(height: 12),
                  Text(
                    'No transactions yet.',
                    style: TextStyle(
                      color: AppColors.grey500,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Expanded(
            child: ListView.builder(
              physics: const BouncingScrollPhysics(),
              itemCount: count,
              itemBuilder: (context, index) {
                final transaction = transactionState.transactions[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: TransactionListTile(
                    transaction: transaction,
                    onDelete: () => context.read<TransactionBloc>().add(
                      DeleteTransactionEvent(transaction.id),
                    ),
                    onTap: () => _openEditSheet(context, transaction),
                  ),
                );
              },
            ),
          ),
      ],
    );
  }
}
