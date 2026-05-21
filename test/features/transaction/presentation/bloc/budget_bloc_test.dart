import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendarc/core/errors/failures.dart';
import 'package:spendarc/features/transaction/domain/entities/budget.dart';
import 'package:spendarc/features/transaction/domain/usecases/get_budget_limit.dart';
import 'package:spendarc/features/transaction/domain/usecases/update_budget_limit.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_state.dart';

class MockGetBudgetLimit extends Mock implements GetBudgetLimit {}
class MockUpdateBudgetLimit extends Mock implements UpdateBudgetLimit {}

void main() {
  late BudgetBloc bloc;
  late MockGetBudgetLimit mockGetBudgetLimit;
  late MockUpdateBudgetLimit mockUpdateBudgetLimit;

  setUpAll(() {
    registerFallbackValue(const UpdateBudgetParams(category: 'Food', limit: 2000.0));
  });

  setUp(() {
    mockGetBudgetLimit = MockGetBudgetLimit();
    mockUpdateBudgetLimit = MockUpdateBudgetLimit();

    bloc = BudgetBloc(
      getBudgetLimit: mockGetBudgetLimit,
      updateBudgetLimit: mockUpdateBudgetLimit,
    );
  });

  tearDown(() {
    bloc.close();
  });

  final tBudget = Budget(category: 'Food', categoryLimit: 1500.0);

  test('initial state should be BudgetInitial', () {
    expect(bloc.state, equals(const BudgetInitial()));
  });

  group('LoadBudgetLimitEvent', () {
    blocTest<BudgetBloc, BudgetState>(
      'should emit [BudgetLoading, BudgetLoaded] when getBudgetLimit succeeds',
      build: () {
        when(() => mockGetBudgetLimit(any()))
            .thenAnswer((_) async => Right(tBudget));
        return bloc;
      },
      act: (b) => b.add(const LoadBudgetLimitEvent('Food')),
      expect: () => [
        const BudgetLoading(budget: null, categoryBudgets: {}),
        BudgetLoaded(budget: tBudget, categoryBudgets: {'Food': tBudget}),
      ],
      verify: (_) {
        verify(() => mockGetBudgetLimit('Food')).called(1);
      },
    );

    blocTest<BudgetBloc, BudgetState>(
      'should emit [BudgetLoading, BudgetActionFailure] when getBudgetLimit fails',
      build: () {
        when(() => mockGetBudgetLimit(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Database error')));
        return bloc;
      },
      act: (b) => b.add(const LoadBudgetLimitEvent('Food')),
      expect: () => [
        const BudgetLoading(budget: null, categoryBudgets: {}),
        BudgetActionFailure(
          budget: const Budget(category: 'Food', categoryLimit: 2000.0),
          categoryBudgets: const {},
          errorMessage: 'Database error',
        ),
      ],
    );
  });

  group('UpdateBudgetLimitEvent - Optimistic Update & Rollback', () {
    const tAllBudget = Budget(category: 'All', categoryLimit: 2000.0);
    const seededCategories = {
      'Food': Budget(category: 'Food', categoryLimit: 1500.0),
      'Bills': Budget(category: 'Bills', categoryLimit: 125.0),
      'Entertainment': Budget(category: 'Entertainment', categoryLimit: 125.0),
      'Shopping': Budget(category: 'Shopping', categoryLimit: 125.0),
      'Travel': Budget(category: 'Travel', categoryLimit: 125.0),
    };

    blocTest<BudgetBloc, BudgetState>(
      'should emit optimistic BudgetLoaded with proportional scaling and succeed',
      build: () {
        when(() => mockUpdateBudgetLimit(any()))
            .thenAnswer((_) async => const Right(unit));
        return bloc;
      },
      seed: () => const BudgetLoaded(budget: tAllBudget, categoryBudgets: seededCategories),
      act: (b) => b.add(const UpdateBudgetLimitEvent(category: 'Food', newLimit: 1800.0)),
      expect: () => [
        // Optimistic state emitted:
        const BudgetLoaded(
          budget: tAllBudget,
          categoryBudgets: {
            'Food': Budget(category: 'Food', categoryLimit: 1800.0),
            'Bills': Budget(category: 'Bills', categoryLimit: 50.0),
            'Entertainment': Budget(category: 'Entertainment', categoryLimit: 50.0),
            'Shopping': Budget(category: 'Shopping', categoryLimit: 50.0),
            'Travel': Budget(category: 'Travel', categoryLimit: 50.0),
          },
        ),
      ],
      verify: (_) {
        verify(() => mockUpdateBudgetLimit(any())).called(5);
      },
    );

    blocTest<BudgetBloc, BudgetState>(
      'should emit optimistic state instantly, then roll back to previous budgets on failure',
      build: () {
        when(() => mockUpdateBudgetLimit(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Write failed')));
        return bloc;
      },
      seed: () => const BudgetLoaded(budget: tAllBudget, categoryBudgets: seededCategories),
      act: (b) => b.add(const UpdateBudgetLimitEvent(category: 'Food', newLimit: 1800.0)),
      expect: () => [
        // 1. Optimistic update:
        const BudgetLoaded(
          budget: tAllBudget,
          categoryBudgets: {
            'Food': Budget(category: 'Food', categoryLimit: 1800.0),
            'Bills': Budget(category: 'Bills', categoryLimit: 50.0),
            'Entertainment': Budget(category: 'Entertainment', categoryLimit: 50.0),
            'Shopping': Budget(category: 'Shopping', categoryLimit: 50.0),
            'Travel': Budget(category: 'Travel', categoryLimit: 50.0),
          },
        ),
        // 2. Failure rollback:
        const BudgetActionFailure(
          budget: tAllBudget,
          categoryBudgets: seededCategories,
          errorMessage: 'Failed to update budget limit: Write failed',
        ),
      ],
      verify: (_) {
        verify(() => mockUpdateBudgetLimit(any())).called(5);
      },
    );

    blocTest<BudgetBloc, BudgetState>(
      'should enforce committed-spend locks: clamp limit to spent amount and scale others based on flexible portions',
      build: () {
        when(() => mockUpdateBudgetLimit(any()))
            .thenAnswer((_) async => const Right(unit));
        return bloc;
      },
      seed: () => const BudgetLoaded(budget: tAllBudget, categoryBudgets: seededCategories),
      act: (b) => b.add(const UpdateBudgetLimitEvent(
        category: 'Food',
        newLimit: 1400.0,
        categorySpends: {
          'Food': 1450.0,
          'Bills': 50.0,
          'Entertainment': 50.0,
          'Shopping': 50.0,
          'Travel': 50.0,
        },
      )),
      expect: () => [
        const BudgetLoaded(
          budget: tAllBudget,
          categoryBudgets: {
            'Food': Budget(category: 'Food', categoryLimit: 1450.0),
            'Bills': Budget(category: 'Bills', categoryLimit: 137.5),
            'Entertainment': Budget(category: 'Entertainment', categoryLimit: 137.5),
            'Shopping': Budget(category: 'Shopping', categoryLimit: 137.5),
            'Travel': Budget(category: 'Travel', categoryLimit: 137.5),
          },
        ),
      ],
    );

    blocTest<BudgetBloc, BudgetState>(
      'should clamp target category limit to prevent forcing other categories below their spent amounts',
      build: () {
        when(() => mockUpdateBudgetLimit(any()))
            .thenAnswer((_) async => const Right(unit));
        return bloc;
      },
      seed: () => const BudgetLoaded(budget: tAllBudget, categoryBudgets: seededCategories),
      act: (b) => b.add(const UpdateBudgetLimitEvent(
        category: 'Food',
        newLimit: 1900.0,
        categorySpends: {
          'Food': 1000.0,
          'Bills': 100.0,
          'Entertainment': 100.0,
          'Shopping': 100.0,
          'Travel': 100.0,
        },
      )),
      expect: () => [
        const BudgetLoaded(
          budget: tAllBudget,
          categoryBudgets: {
            'Food': Budget(category: 'Food', categoryLimit: 1600.0),
            'Bills': Budget(category: 'Bills', categoryLimit: 100.0),
            'Entertainment': Budget(category: 'Entertainment', categoryLimit: 100.0),
            'Shopping': Budget(category: 'Shopping', categoryLimit: 100.0),
            'Travel': Budget(category: 'Travel', categoryLimit: 100.0),
          },
        ),
      ],
    );
  });
}
