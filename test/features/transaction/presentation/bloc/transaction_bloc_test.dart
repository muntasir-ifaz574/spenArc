import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendarc/core/errors/failures.dart';
import 'package:spendarc/core/usecases/usecase.dart';
import 'package:spendarc/features/transaction/domain/entities/transaction.dart';
import 'package:spendarc/features/transaction/domain/usecases/add_transaction.dart';
import 'package:spendarc/features/transaction/domain/usecases/delete_transaction.dart';
import 'package:spendarc/features/transaction/domain/usecases/get_transactions.dart';
import 'package:spendarc/features/transaction/domain/usecases/sync_transactions.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_state.dart';

class MockGetTransactions extends Mock implements GetTransactions {}
class MockAddTransaction extends Mock implements AddTransaction {}
class MockDeleteTransaction extends Mock implements DeleteTransaction {}
class MockSyncTransactions extends Mock implements SyncTransactions {}

void main() {
  late TransactionBloc bloc;
  late MockGetTransactions mockGetTransactions;
  late MockAddTransaction mockAddTransaction;
  late MockDeleteTransaction mockDeleteTransaction;
  late MockSyncTransactions mockSyncTransactions;

  setUpAll(() {
    registerFallbackValue(const NoParams());
    registerFallbackValue(AddTransactionParams(
      Transaction(
        id: '1',
        title: 'Temp',
        amount: 0.0,
        date: DateTime.now(),
        category: 'Food',
      ),
    ));
    registerFallbackValue(const DeleteTransactionParams('1'));
  });

  setUp(() {
    mockGetTransactions = MockGetTransactions();
    mockAddTransaction = MockAddTransaction();
    mockDeleteTransaction = MockDeleteTransaction();
    mockSyncTransactions = MockSyncTransactions();

    bloc = TransactionBloc(
      getTransactions: mockGetTransactions,
      addTransaction: mockAddTransaction,
      deleteTransaction: mockDeleteTransaction,
      syncTransactions: mockSyncTransactions,
    );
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
    title: 'Electricity Bill',
    amount: 85.0,
    date: tDate,
    category: 'Bills',
    isSynced: false,
  );
  final tList = [tTransaction1, tTransaction2];

  test('initial state should be TransactionInitial', () {
    expect(bloc.state, equals(const TransactionInitial()));
  });

  group('LoadTransactionsEvent', () {
    blocTest<TransactionBloc, TransactionState>(
      'should emit [TransactionLoading, TransactionLoaded] when getTransactions succeeds',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => Right(tList));
        return bloc;
      },
      act: (b) => b.add(const LoadTransactionsEvent()),
      expect: () => [
        const TransactionLoading(transactions: []),
        TransactionLoaded(transactions: tList),
      ],
      verify: (_) {
        verify(() => mockGetTransactions(const NoParams())).called(1);
      },
    );

    blocTest<TransactionBloc, TransactionState>(
      'should emit [TransactionLoading, TransactionActionFailure] when getTransactions fails',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Database error')));
        return bloc;
      },
      act: (b) => b.add(const LoadTransactionsEvent()),
      expect: () => [
        const TransactionLoading(transactions: []),
        const TransactionActionFailure(
          transactions: [],
          errorMessage: 'Database error',
        ),
      ],
    );
  });

  group('AddTransactionEvent - Optimistic Update & Rollback', () {
    final newTx = Transaction(
      id: 'tx3',
      title: 'Movie',
      amount: 12.0,
      date: tDate,
      category: 'Entertainment',
      isSynced: false,
    );

    blocTest<TransactionBloc, TransactionState>(
      'should emit optimistic TransactionLoaded, then reload on success',
      build: () {
        // Mock getTransactions for when it reloads
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => Right([newTx, ...tList]));
        when(() => mockAddTransaction(any()))
            .thenAnswer((_) async => const Right(unit));
        return bloc;
      },
      seed: () => TransactionLoaded(transactions: tList),
      act: (b) => b.add(AddTransactionEvent(newTx)),
      expect: () => [
        // 1. Optimistic loaded state is emitted synchronously:
        TransactionLoaded(transactions: [newTx, ...tList]),
        // 2. Reload triggers loading state:
        TransactionLoading(transactions: [newTx, ...tList]),
        // 3. Final refreshed state:
        TransactionLoaded(transactions: [newTx, ...tList]),
      ],
      verify: (_) {
        verify(() => mockAddTransaction(AddTransactionParams(newTx))).called(1);
        verify(() => mockGetTransactions(const NoParams())).called(1);
      },
    );

    blocTest<TransactionBloc, TransactionState>(
      'should emit optimistic state, then roll back to original list on failure',
      build: () {
        when(() => mockAddTransaction(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Write locked')));
        return bloc;
      },
      seed: () => TransactionLoaded(transactions: tList),
      act: (b) => b.add(AddTransactionEvent(newTx)),
      expect: () => [
        // 1. Optimistic update:
        TransactionLoaded(transactions: [newTx, ...tList]),
        // 2. Failure rollback:
        TransactionActionFailure(
          transactions: tList,
          errorMessage: 'Failed to add transaction: Write locked',
        ),
      ],
      verify: (_) {
        verify(() => mockAddTransaction(AddTransactionParams(newTx))).called(1);
        verifyNever(() => mockGetTransactions(any()));
      },
    );
  });

  group('DeleteTransactionEvent - Optimistic Update & Rollback', () {
    const deleteId = 'tx2';

    blocTest<TransactionBloc, TransactionState>(
      'should emit optimistic list with item removed, then reload on success',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => Right([tTransaction1]));
        when(() => mockDeleteTransaction(any()))
            .thenAnswer((_) async => const Right(unit));
        return bloc;
      },
      seed: () => TransactionLoaded(transactions: tList),
      act: (b) => b.add(const DeleteTransactionEvent(deleteId)),
      expect: () => [
        // 1. Optimistic update (tx2 is removed):
        TransactionLoaded(transactions: [tTransaction1]),
        // 2. Reload triggers loading state:
        TransactionLoading(transactions: [tTransaction1]),
        // 3. Final refreshed loaded state:
        TransactionLoaded(transactions: [tTransaction1]),
      ],
      verify: (_) {
        verify(() => mockDeleteTransaction(const DeleteTransactionParams(deleteId))).called(1);
        verify(() => mockGetTransactions(const NoParams())).called(1);
      },
    );

    blocTest<TransactionBloc, TransactionState>(
      'should emit optimistic list with item removed, then rollback on failure',
      build: () {
        when(() => mockDeleteTransaction(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Delete error')));
        return bloc;
      },
      seed: () => TransactionLoaded(transactions: tList),
      act: (b) => b.add(const DeleteTransactionEvent(deleteId)),
      expect: () => [
        // 1. Optimistic update:
        TransactionLoaded(transactions: [tTransaction1]),
        // 2. Rollback to original full list:
        TransactionActionFailure(
          transactions: tList,
          errorMessage: 'Failed to delete transaction: Delete error',
        ),
      ],
      verify: (_) {
        verify(() => mockDeleteTransaction(const DeleteTransactionParams(deleteId))).called(1);
        verifyNever(() => mockGetTransactions(any()));
      },
    );
  });
}
