import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:mocktail/mocktail.dart';
import 'package:spendarc/app.dart';
import 'package:spendarc/core/services/session_service.dart';
import 'package:spendarc/features/transaction/domain/entities/transaction.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/transaction_state.dart';

import 'package:spendarc/features/transaction/domain/entities/budget.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/budget_state.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_bloc.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_event.dart';
import 'package:spendarc/features/transaction/presentation/bloc/trend_state.dart';

class MockTransactionBloc extends MockBloc<TransactionEvent, TransactionState> implements TransactionBloc {}
class MockBudgetBloc extends MockBloc<BudgetEvent, BudgetState> implements BudgetBloc {}
class MockTrendBloc extends MockBloc<TrendEvent, TrendState> implements TrendBloc {}

class FakeTransactionEvent extends Fake implements TransactionEvent {}

void main() {
  late MockTransactionBloc mockTransactionBloc;
  late MockBudgetBloc mockBudgetBloc;
  late MockTrendBloc mockTrendBloc;
  late SessionService testSessionService;

  setUpAll(() {
    registerFallbackValue(FakeTransactionEvent());
    registerFallbackValue(Transaction(
      id: 'fallback',
      title: 'fallback',
      amount: 0.0,
      date: DateTime.now(),
      category: 'fallback',
    ));
  });

  setUp(() {
    mockTransactionBloc = MockTransactionBloc();
    mockBudgetBloc = MockBudgetBloc();
    mockTrendBloc = MockTrendBloc();
    testSessionService = SessionService(isAuthenticated: true);
    
    final sl = GetIt.instance;
    sl.allowReassignment = true;
    sl.registerFactory<TransactionBloc>(() => mockTransactionBloc);
    sl.registerFactory<BudgetBloc>(() => mockBudgetBloc);
    sl.registerFactory<TrendBloc>(() => mockTrendBloc);

    when(() => mockTransactionBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockBudgetBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => mockTrendBloc.stream).thenAnswer((_) => const Stream.empty());

    when(() => mockBudgetBloc.state).thenReturn(
      const BudgetLoaded(budget: Budget(category: 'All', categoryLimit: 2000.0)),
    );
    when(() => mockTrendBloc.state).thenReturn(
      const TrendLoaded(
          points: [100.0, 200.0, 150.0, 300.0, 250.0],
          labels: ['Wk -4', 'Wk -3', 'Wk -2', 'Wk -1', 'Current'],
          timeframe: 'weekly',
      ),
    );
  });

  tearDown(() async {
    await GetIt.instance.reset();
  });

  testWidgets('renders splash page correctly on boot and navigates to dashboard', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(580, 1200);
    tester.view.devicePixelRatio = 1.0;

    when(() => mockTransactionBloc.state).thenReturn(
      const TransactionLoaded(transactions: []),
    );

    await tester.pumpWidget(MyApp(sessionService: testSessionService));

    // Verify Splash Screen elements exist initially
    expect(find.text('SpendArc'), findsOneWidget);
    expect(find.text('Track. Save. Flow.'), findsOneWidget);

    // Verify Dashboard screen elements are not rendered yet
    expect(find.text('BALANCE OVERVIEW'), findsNothing);

    // Advance clock past the splash screen delay to trigger transition
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Verify Dashboard screen elements are now rendered
    expect(find.text('BALANCE OVERVIEW'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('bootstraps dashboard correctly and renders essential elements', (WidgetTester tester) async {
    // Set a large viewport size so all slivers (header, chart, and list tiles) are fully laid out and visible
    tester.view.physicalSize = const Size(1440, 2400);
    tester.view.devicePixelRatio = 1.0;

    final mockTransactions = [
      Transaction(
        id: 'tx_smoke_1',
        title: 'Coffee',
        amount: 4.75,
        date: DateTime.now(),
        category: 'Food',
        isSynced: true,
      ),
      Transaction(
        id: 'tx_smoke_2',
        title: 'Internet',
        amount: 60.0,
        date: DateTime.now(),
        category: 'Bills',
        isSynced: false,
      ),
    ];

    // Stub the BLoC's state to provide loaded transactions so widgets populate
    when(() => mockTransactionBloc.state).thenReturn(
      TransactionLoaded(transactions: mockTransactions),
    );

    // Pump MyApp and advance past Splash Screen
    await tester.pumpWidget(MyApp(sessionService: testSessionService));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Verify title is rendered
    expect(find.text('SpendArc'), findsAtLeastNWidgets(1));

    // Verify floating action button exists
    expect(find.byType(FloatingActionButton), findsOneWidget);

    // Verify loaded transaction titles exist in the list
    expect(find.text('Coffee'), findsOneWidget);
    expect(find.text('Internet'), findsOneWidget);

    // Verify the visual representations of amounts exist
    expect(find.text('-\$4.75'), findsOneWidget);
    expect(find.text('-\$60.00'), findsOneWidget);

    // Clean up viewport configuration
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('renders balance overview section correctly with deposits and spends', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(580, 1200);
    tester.view.devicePixelRatio = 1.0;

    final mockTransactions = [
      Transaction(
        id: 'tx_dep_1',
        title: 'Salary',
        amount: 5000.0,
        date: DateTime.now(),
        category: 'Deposit',
        isSynced: true,
      ),
      Transaction(
        id: 'tx_spend_1',
        title: 'Groceries',
        amount: 500.0,
        date: DateTime.now(),
        category: 'Food',
        isSynced: false,
      ),
    ];

    when(() => mockTransactionBloc.state).thenReturn(
      TransactionLoaded(transactions: mockTransactions),
    );

    // Pump MyApp and advance past Splash Screen
    await tester.pumpWidget(MyApp(sessionService: testSessionService));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Verify balance section is present
    expect(find.text('BALANCE OVERVIEW'), findsOneWidget);
    expect(find.text('Available Balance'), findsOneWidget);
    expect(find.text('+\$4500.00'), findsOneWidget);
    expect(find.text('Total Deposit'), findsOneWidget);
    expect(find.text('\$5000.00'), findsOneWidget);
    expect(find.text('Total Spend'), findsOneWidget);
    expect(find.text('\$500.00'), findsOneWidget);
    
    // Target spend is (500 / 2000) * 100 = 25.0%
    expect(find.text('25.0%'), findsOneWidget);

    // Verify transaction entries rendering correctly
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('+\$5000.00'), findsOneWidget);
    expect(find.text('-\$500.00'), findsOneWidget);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('adding deposit hides category dropdown and submits deposit category', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(580, 1200);
    tester.view.devicePixelRatio = 1.0;

    when(() => mockTransactionBloc.state).thenReturn(
      const TransactionLoaded(transactions: []),
    );

    // Pump MyApp and advance past Splash Screen
    await tester.pumpWidget(MyApp(sessionService: testSessionService));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Tap Floating Action Button
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    // Verify dialog is open and shows "Add New Transaction"
    expect(find.text('Add New Transaction'), findsOneWidget);
    
    // By default, category selector is visible since "Spend" is active
    expect(find.text('Category'), findsOneWidget);

    // Tap on Deposit tab in sheet
    await tester.tap(find.text('Deposit / Income'));
    await tester.pumpAndSettle();

    // Category selection dropdown should be hidden when Deposit is active
    expect(find.text('Category'), findsNothing);

    // Enter details and submit
    await tester.enterText(find.bySemanticsLabel('Title / Description'), 'Bonus Pay');
    await tester.enterText(find.bySemanticsLabel('Amount (\$)'), '1000');
    await tester.pumpAndSettle();

    // Click submit
    await tester.tap(find.text('Add Optimistically'));
    await tester.pumpAndSettle();

    // Verify that the callback is invoked with a Transaction of category 'Deposit'
    verify(() => mockTransactionBloc.add(any(that: isA<AddTransactionEvent>().having(
      (e) => e.transaction.category,
      'category',
      'Deposit',
    )))).called(1);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });

  testWidgets('tapping a transaction tile opens pre-populated edit sheet and dispatches edit event with same ID', (WidgetTester tester) async {
    final originalTx = Transaction(
      id: 'tx_to_edit_123',
      title: 'Rent Payment',
      amount: 1200.0,
      date: DateTime.now(),
      category: 'Bills',
      isSynced: true,
    );

    tester.view.physicalSize = const Size(580, 1200);
    tester.view.devicePixelRatio = 1.0;

    when(() => mockTransactionBloc.state).thenReturn(
      TransactionLoaded(transactions: [originalTx]),
    );

    // Pump MyApp and advance past Splash Screen
    await tester.pumpWidget(MyApp(sessionService: testSessionService));
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    // Verify initial transaction rendering
    expect(find.text('Rent Payment'), findsOneWidget);
    expect(find.text('-\$1200.00'), findsOneWidget);

    // Tap on the transaction tile to edit
    await tester.tap(find.text('Rent Payment'));
    await tester.pumpAndSettle();

    // Verify edit sheet is shown and title is pre-filled
    expect(find.text('Edit Transaction'), findsOneWidget);
    expect(find.text('Rent Payment'), findsNWidgets(2)); // list tile + input field
    expect(find.text('1200.0'), findsOneWidget);

    // Enter modified details
    await tester.enterText(find.bySemanticsLabel('Title / Description'), 'Rent Updated');
    await tester.enterText(find.bySemanticsLabel('Amount (\$)'), '1300');
    await tester.pumpAndSettle();

    // Click submit/save changes button
    await tester.tap(find.text('Save Changes'));
    await tester.pumpAndSettle();

    // Verify that the edit is dispatched via AddTransactionEvent, retaining original ID and date
    verify(() => mockTransactionBloc.add(any(that: isA<AddTransactionEvent>().having(
      (e) => e.transaction.id,
      'id',
      'tx_to_edit_123',
    ).having(
      (e) => e.transaction.title,
      'title',
      'Rent Updated',
    ).having(
      (e) => e.transaction.amount,
      'amount',
      1300.0,
    ).having(
      (e) => e.transaction.category,
      'category',
      'Bills',
    )))).called(1);

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
