import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:spendarc/core/theme/app_colors.dart';
import '../../domain/entities/transaction.dart';

class TransactionListTile extends StatelessWidget {
  final Transaction transaction;
  final VoidCallback onDelete;
  final VoidCallback onTap;

  const TransactionListTile({
    super.key,
    required this.transaction,
    required this.onDelete,
    required this.onTap,
  });

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Food':
        return Icons.restaurant;
      case 'Bills':
        return Icons.receipt_long;
      case 'Entertainment':
        return Icons.movie;
      case 'Shopping':
        return Icons.shopping_bag;
      case 'Travel':
        return Icons.flight;
      case 'Deposit':
        return Icons.account_balance_wallet_rounded;
      default:
        return Icons.attach_money;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Food':
        return AppColors.orangeAccent;
      case 'Bills':
        return AppColors.redAccent;
      case 'Entertainment':
        return AppColors.purpleAccent;
      case 'Shopping':
        return AppColors.blueAccent;
      case 'Travel':
        return AppColors.greenAccent;
      case 'Deposit':
        return AppColors.deposit;
      default:
        return AppColors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(transaction.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.redAccent.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: AppColors.white),
      ),
      child: Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: AppColors.grey800),
        ),
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.4),
        child: ListTile(
          onTap: onTap,
          leading: Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _getCategoryColor(transaction.category).withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _getCategoryIcon(transaction.category),
              color: _getCategoryColor(transaction.category),
            ),
          ),
          title: Text(
            transaction.title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          subtitle: Text(
            DateFormat('MMM dd, yyyy • hh:mm a').format(transaction.date),
            style: TextStyle(color: AppColors.grey500, fontSize: 12),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                transaction.category == 'Deposit'
                    ? '+\$${transaction.amount.toStringAsFixed(2)}'
                    : '-\$${transaction.amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                  color: transaction.category == 'Deposit'
                      ? AppColors.deposit
                      : AppColors.redAccent,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                transaction.isSynced ? Icons.cloud_done : Icons.cloud_queue,
                color: transaction.isSynced ? AppColors.greenAccent : AppColors.amberAccent,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
