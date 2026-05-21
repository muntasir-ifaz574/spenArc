import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_paginated_transactions.dart';
import 'history_event.dart';
import 'history_state.dart';

class HistoryBloc extends Bloc<HistoryEvent, HistoryState> {
  final GetPaginatedTransactions getPaginatedTransactions;
  static const int _pageSize = 20;

  HistoryBloc({
    required this.getPaginatedTransactions,
  }) : super(HistoryState.initial()) {
    on<LoadHistoryEvent>(_onLoadHistory);
    on<LoadNextPageEvent>(_onLoadNextPage);
    on<ChangeFiltersEvent>(_onChangeFilters);
  }

  Future<void> _onLoadHistory(
    LoadHistoryEvent event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(
      isInitialLoading: true,
      errorMessage: null,
      transactions: [],
      currentPage: 1,
      hasReachedMax: false,
    ));

    final result = await getPaginatedTransactions(
      GetPaginatedTransactionsParams(
        page: 1,
        limit: _pageSize,
        category: state.categoryFilter,
        sortByRecent: state.sortByRecent,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        isInitialLoading: false,
        errorMessage: failure.message,
      )),
      (list) => emit(state.copyWith(
        isInitialLoading: false,
        transactions: list,
        currentPage: 1,
        hasReachedMax: list.length < _pageSize,
      )),
    );
  }

  Future<void> _onLoadNextPage(
    LoadNextPageEvent event,
    Emitter<HistoryState> emit,
  ) async {
    if (state.hasReachedMax || state.isLoadingMore || state.isInitialLoading) {
      return;
    }

    emit(state.copyWith(isLoadingMore: true));

    final nextPage = state.currentPage + 1;
    final result = await getPaginatedTransactions(
      GetPaginatedTransactionsParams(
        page: nextPage,
        limit: _pageSize,
        category: state.categoryFilter,
        sortByRecent: state.sortByRecent,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        isLoadingMore: false,
        errorMessage: failure.message,
      )),
      (list) {
        emit(state.copyWith(
          isLoadingMore: false,
          transactions: List.from(state.transactions)..addAll(list),
          currentPage: nextPage,
          hasReachedMax: list.length < _pageSize,
        ));
      },
    );
  }

  Future<void> _onChangeFilters(
    ChangeFiltersEvent event,
    Emitter<HistoryState> emit,
  ) async {
    emit(state.copyWith(
      categoryFilter: event.categoryFilter,
      sortByRecent: event.sortByRecent,
      isInitialLoading: true,
      transactions: [],
      currentPage: 1,
      hasReachedMax: false,
      errorMessage: null,
    ));

    final result = await getPaginatedTransactions(
      GetPaginatedTransactionsParams(
        page: 1,
        limit: _pageSize,
        category: event.categoryFilter,
        sortByRecent: event.sortByRecent,
      ),
    );

    result.fold(
      (failure) => emit(state.copyWith(
        isInitialLoading: false,
        errorMessage: failure.message,
      )),
      (list) => emit(state.copyWith(
        isInitialLoading: false,
        transactions: list,
        currentPage: 1,
        hasReachedMax: list.length < _pageSize,
      )),
    );
  }
}
