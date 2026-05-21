import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendarc/core/errors/failures.dart';
import 'package:spendarc/core/usecases/usecase.dart';
import 'package:spendarc/features/transaction/domain/entities/transaction.dart';
import 'package:spendarc/features/transaction/domain/usecases/get_transactions.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_state.dart';

class MockGetTransactions extends Mock implements GetTransactions {}

void main() {
  late TrendBloc bloc;
  late MockGetTransactions mockGetTransactions;

  setUpAll(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    registerFallbackValue(const NoParams());
  });

  setUp(() {
    mockGetTransactions = MockGetTransactions();
    bloc = TrendBloc(getTransactions: mockGetTransactions);
  });

  tearDown(() {
    bloc.close();
  });

  test('initial state should be TrendInitial', () {
    expect(bloc.state, equals(const TrendInitial()));
  });

  group('SwitchTimeframeEvent', () {
    final now = DateTime.now();
    final tx1 = Transaction(
      id: 'tx1',
      title: 'Current Tx',
      amount: 50.0,
      date: now,
      category: 'Food',
    );
    final tx2 = Transaction(
      id: 'tx2',
      title: 'Last Week Tx',
      amount: 100.0,
      date: now.subtract(const Duration(days: 8)),
      category: 'Bills',
    );
    final tList = [tx1, tx2];

    blocTest<TrendBloc, TrendState>(
      'should emit [TrendLoading, TrendLoaded] with weekly computed trends on success',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => Right(tList));
        return bloc;
      },
      act: (b) => b.add(const SwitchTimeframeEvent('weekly')),
      expect: () => [
        const TrendLoading(),
        isA<TrendLoaded>().having((s) => s.timeframe, 'timeframe', 'weekly')
                           .having((s) => s.points.length, 'points length', 5)
                           .having((s) => s.labels.length, 'labels length', 5),
      ],
      verify: (_) {
        verify(() => mockGetTransactions(const NoParams())).called(1);
      },
    );

    blocTest<TrendBloc, TrendState>(
      'should emit [TrendLoading, TrendLoaded] with empty points when transaction list is empty',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => const Right([]));
        return bloc;
      },
      act: (b) => b.add(const SwitchTimeframeEvent('weekly')),
      expect: () => [
        const TrendLoading(),
        const TrendLoaded(points: [], labels: [], timeframe: 'weekly'),
      ],
    );

    blocTest<TrendBloc, TrendState>(
      'should emit [TrendLoading, TrendFailure] when getTransactions fails',
      build: () {
        when(() => mockGetTransactions(any()))
            .thenAnswer((_) async => const Left(CacheFailure('Fetch error')));
        return bloc;
      },
      act: (b) => b.add(const SwitchTimeframeEvent('weekly')),
      expect: () => [
        const TrendLoading(),
        const TrendFailure('Failed to load trends: Fetch error'),
      ],
    );
  });
}
