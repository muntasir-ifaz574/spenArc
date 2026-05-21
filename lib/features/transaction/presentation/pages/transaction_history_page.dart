import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/theme/app_colors.dart';
import '../bloc/history_bloc.dart';
import '../bloc/history_event.dart';
import '../bloc/history_state.dart';
import '../bloc/transaction_bloc.dart';
import '../bloc/transaction_event.dart';
import '../bloc/transaction_state.dart';
import '../widgets/transaction_list_tile.dart';
import '../widgets/add_transaction_sheet.dart';

class TransactionHistoryPage extends StatelessWidget {
  const TransactionHistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<HistoryBloc>(
      create: (_) => sl<HistoryBloc>()..add(const LoadHistoryEvent()),
      child: const TransactionHistoryView(),
    );
  }
}

class TransactionHistoryView extends StatefulWidget {
  const TransactionHistoryView({super.key});

  @override
  State<TransactionHistoryView> createState() => _TransactionHistoryViewState();
}

class _TransactionHistoryViewState extends State<TransactionHistoryView> {
  final ScrollController _scrollController = ScrollController();
  final List<String> _categories = [
    'All',
    'Deposit',
    'Food',
    'Bills',
    'Entertainment',
    'Shopping',
    'Travel'
  ];

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isBottom) {
      context.read<HistoryBloc>().add(const LoadNextPageEvent());
    }
  }

  bool get _isBottom {
    if (!_scrollController.hasClients) return false;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.offset;
    return currentScroll >= (maxScroll - 200);
  }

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
              child: Text(
                message,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<TransactionBloc, TransactionState>(
          listener: (context, state) {
            if (state is TransactionActionFailure) {
              _showErrorSnackBar(context, state.errorMessage ?? 'An error occurred.');
            } else if (state is TransactionLoaded) {
              context.read<HistoryBloc>().add(const LoadHistoryEvent());
            }
          },
        ),
        BlocListener<HistoryBloc, HistoryState>(
          listener: (context, state) {
            if (state.errorMessage != null) {
              _showErrorSnackBar(context, state.errorMessage!);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBg,
        appBar: AppBar(
          backgroundColor: AppColors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.white),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: const Text(
            'Transaction History',
            style: TextStyle(fontWeight: FontWeight.w900, color: AppColors.white, fontSize: 20),
          ),
          centerTitle: false,
        ),
        body: Column(
          children: [
            _buildCategorySelector(),

            _buildSortingAndStatsHeader(),

            Expanded(
              child: _buildTransactionList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategorySelector() {
    final activeCategory = context.watch<HistoryBloc>().state.categoryFilter;
    final sortByRecent = context.watch<HistoryBloc>().state.sortByRecent;

    return Container(
      height: 48,
      margin: const EdgeInsets.only(top: 8, bottom: 4),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _categories.length,
        itemBuilder: (context, index) {
          final category = _categories[index];
          final isSelected = activeCategory == category;
          final isDeposit = category == 'Deposit';

          Color selectedColor = AppColors.primary;
          if (isDeposit) {
            selectedColor = AppColors.deposit;
          }

          return GestureDetector(
            onTap: () {
              context.read<HistoryBloc>().add(ChangeFiltersEvent(
                    categoryFilter: category,
                    sortByRecent: sortByRecent,
                  ),
              );
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected ? selectedColor : AppColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: isSelected ? AppColors.transparent : AppColors.grey800,
                ),
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: selectedColor.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : null,
              ),
              child: Text(
                category,
                style: TextStyle(
                  color: isSelected ? AppColors.white : AppColors.grey400,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSortingAndStatsHeader() {
    final state = context.watch<HistoryBloc>().state;
    final isRecent = state.sortByRecent;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 12.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing ${state.transactions.length} items',
            style: TextStyle(
              color: AppColors.grey500,
              fontSize: 13,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.5,
            ),
          ),
          GestureDetector(
            onTap: () {
              context.read<HistoryBloc>().add(ChangeFiltersEvent(
                    categoryFilter: state.categoryFilter,
                    sortByRecent: !isRecent,
                  ));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.grey800),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.sort_rounded,
                    color: Theme.of(context).colorScheme.primary,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    isRecent ? 'Recent First' : 'Oldest First',
                    style: const TextStyle(
                      color: AppColors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionList() {
    final state = context.watch<HistoryBloc>().state;

    if (state.isInitialLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    if (state.transactions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_off_rounded, size: 64, color: AppColors.grey700),
            const SizedBox(height: 12),
            Text(
              'No match found.',
              style: TextStyle(color: AppColors.grey500, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              'Try changing your category search filter.',
              style: TextStyle(color: AppColors.grey600, fontSize: 13),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 40),
      itemCount: state.transactions.length + (state.isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index == state.transactions.length) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20.0),
            child: Center(
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5, color: AppColors.primary),
              ),
            ),
          );
        }

        final transaction = state.transactions[index];

        return Padding(
          padding: const EdgeInsets.only(bottom: 12.0),
          child: TransactionListTile(
            transaction: transaction,
            onDelete: () {
              context
                  .read<TransactionBloc>()
                  .add(DeleteTransactionEvent(transaction.id));
            },
            onTap: () {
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
            },
          ),
        );
      },
    );
  }
}
