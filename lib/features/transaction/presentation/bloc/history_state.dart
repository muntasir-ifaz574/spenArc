import 'package:equatable/equatable.dart';
import '../../domain/entities/transaction.dart';

class HistoryState extends Equatable {
  final List<Transaction> transactions;
  final int currentPage;
  final bool hasReachedMax;
  final String? categoryFilter;
  final bool sortByRecent;
  final bool isInitialLoading;
  final bool isLoadingMore;
  final String? errorMessage;

  const HistoryState({
    required this.transactions,
    required this.currentPage,
    required this.hasReachedMax,
    this.categoryFilter,
    required this.sortByRecent,
    required this.isInitialLoading,
    required this.isLoadingMore,
    this.errorMessage,
  });

  factory HistoryState.initial() {
    return const HistoryState(
      transactions: [],
      currentPage: 1,
      hasReachedMax: false,
      categoryFilter: 'All',
      sortByRecent: true,
      isInitialLoading: false,
      isLoadingMore: false,
      errorMessage: null,
    );
  }

  HistoryState copyWith({
    List<Transaction>? transactions,
    int? currentPage,
    bool? hasReachedMax,
    String? categoryFilter,
    bool? sortByRecent,
    bool? isInitialLoading,
    bool? isLoadingMore,
    String? errorMessage,
  }) {
    return HistoryState(
      transactions: transactions ?? this.transactions,
      currentPage: currentPage ?? this.currentPage,
      hasReachedMax: hasReachedMax ?? this.hasReachedMax,
      categoryFilter: categoryFilter ?? this.categoryFilter,
      sortByRecent: sortByRecent ?? this.sortByRecent,
      isInitialLoading: isInitialLoading ?? this.isInitialLoading,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        transactions,
        currentPage,
        hasReachedMax,
        categoryFilter,
        sortByRecent,
        isInitialLoading,
        isLoadingMore,
        errorMessage,
      ];
}
