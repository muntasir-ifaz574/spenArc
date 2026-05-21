import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendarc/core/errors/failures.dart';
import 'package:spendarc/features/transaction/domain/entities/transaction.dart';
import 'package:spendarc/features/transaction/domain/usecases/get_paginated_transactions.dart';
import 'package:spendarc/features/transaction/presentation/bloc/history_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/history_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/history_state.dart';

class MockGetPaginatedTransactions extends Mock implements GetPaginatedTransactions {}

void main() {
  late HistoryBloc bloc;
  late MockGetPaginatedTransactions mockGetPaginatedTransactions;

  setUpAll(() {
    registerFallbackValue(const GetPaginatedTransactionsParams(
      page: 1,
      limit: 20,
      category: 'All',
      sortByRecent: true,
    ));
  });

  setUp(() {
    mockGetPaginatedTransactions = MockGetPaginatedTransactions();
    bloc = HistoryBloc(getPaginatedTransactions: mockGetPaginatedTransactions);
  });

  tearDown(() {
    bloc.close();
  });

  final tDate = DateTime(2026, 5, 21);
  final tTransaction1 = Transaction(
    id: 'tx1',
    title: 'Lunch',
    amount: 15.5,
    date: tDate,
    category: 'Food',
    isSynced: true,
  );
  final tTransaction2 = Transaction(
    id: 'tx2',
    title: 'Salary Deposit',
    amount: 5000.0,
    date: tDate,
    category: 'Deposit',
    isSynced: true,
  );
  
  final tList = [tTransaction1, tTransaction2];

  test('initial state should be HistoryState.initial()', () {
    expect(bloc.state, equals(HistoryState.initial()));
  });

  group('LoadHistoryEvent', () {
    blocTest<HistoryBloc, HistoryState>(
      'should emit states with isInitialLoading true, then false with transactions when query succeeds',
      build: () {
        when(() => mockGetPaginatedTransactions(any()))
            .thenAnswer((_) async => Right(tList));
        return bloc;
      },
      act: (b) => b.add(const LoadHistoryEvent()),
      expect: () => [
        HistoryState.initial().copyWith(isInitialLoading: true),
        HistoryState.initial().copyWith(
          isInitialLoading: false,
          transactions: tList,
          currentPage: 1,
          hasReachedMax: true,
        ),
      ],
    );

    blocTest<HistoryBloc, HistoryState>(
      'should emit states with errorMessage when query fails',
      build: () {
        when(() => mockGetPaginatedTransactions(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Database read error')));
        return bloc;
      },
      act: (b) => b.add(const LoadHistoryEvent()),
      expect: () => [
        HistoryState.initial().copyWith(isInitialLoading: true),
        HistoryState.initial().copyWith(
          isInitialLoading: false,
          errorMessage: 'Database read error',
        ),
      ],
    );
  });

  group('LoadNextPageEvent', () {
    final page1Transactions = List.generate(
      20,
      (index) => Transaction(
        id: 'tx_$index',
        title: 'Transaction $index',
        amount: 10.0,
        date: tDate,
        category: 'Food',
      ),
    );

    blocTest<HistoryBloc, HistoryState>(
      'should emit loadingMore state and append transactions when next page load succeeds',
      build: () {
        when(() => mockGetPaginatedTransactions(any()))
            .thenAnswer((_) async => Right(tList));
        return bloc;
      },
      seed: () => HistoryState.initial().copyWith(
        transactions: page1Transactions,
        currentPage: 1,
        hasReachedMax: false,
      ),
      act: (b) => b.add(const LoadNextPageEvent()),
      expect: () => [
        HistoryState.initial().copyWith(
          transactions: page1Transactions,
          currentPage: 1,
          hasReachedMax: false,
          isLoadingMore: true,
        ),
        HistoryState.initial().copyWith(
          transactions: [...page1Transactions, ...tList],
          currentPage: 2,
          hasReachedMax: true,
          isLoadingMore: false,
        ),
      ],
    );

    blocTest<HistoryBloc, HistoryState>(
      'should do nothing when hasReachedMax is true',
      build: () => bloc,
      seed: () => HistoryState.initial().copyWith(
        transactions: tList,
        currentPage: 1,
        hasReachedMax: true,
      ),
      act: (b) => b.add(const LoadNextPageEvent()),
      expect: () => [],
    );
  });

  group('ChangeFiltersEvent', () {
    blocTest<HistoryBloc, HistoryState>(
      'should reset list, emit loading, and load first page with new filter criteria',
      build: () {
        when(() => mockGetPaginatedTransactions(any()))
            .thenAnswer((_) async => Right([tTransaction2]));
        return bloc;
      },
      act: (b) => b.add(const ChangeFiltersEvent(
        categoryFilter: 'Deposit',
        sortByRecent: false,
      )),
      expect: () => [
        HistoryState.initial().copyWith(
          categoryFilter: 'Deposit',
          sortByRecent: false,
          isInitialLoading: true,
          transactions: [],
          currentPage: 1,
          hasReachedMax: false,
        ),
        HistoryState.initial().copyWith(
          categoryFilter: 'Deposit',
          sortByRecent: false,
          isInitialLoading: false,
          transactions: [tTransaction2],
          currentPage: 1,
          hasReachedMax: true,
        ),
      ],
    );
  });
}
