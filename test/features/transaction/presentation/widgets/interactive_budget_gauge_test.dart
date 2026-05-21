import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendarc/features/transaction/presentation/widgets/interactive_budget_gauge.dart';
import 'package:spendarc/features/transaction/presentation/widgets/budget_gauge_painter.dart';

void main() {
  Widget createWidgetUnderTest({
    required double currentSpending,
    required double maxBudget,
    required ValueChanged<double> onLimitChanged,
  }) {
    return MaterialApp(
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.dark,
        ),
      ),
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: 300,
            height: 300,
            child: InteractiveBudgetGauge(
              currentSpending: currentSpending,
              maxBudget: maxBudget,
              onLimitChanged: onLimitChanged,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders initial labels correctly', (WidgetTester tester) async {
    double? changedLimit;

    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 600.0,
      maxBudget: 1200.0,
      onLimitChanged: (val) {
        changedLimit = val;
      },
    ));

    // Verify initial layout & text labels
    expect(find.text('BUDGET TARGET'), findsOneWidget);
    expect(find.text('\$1200'), findsOneWidget);
    expect(find.text('Spent: \$600'), findsOneWidget);
    expect(find.text('50% Utilized'), findsOneWidget);

    // Verify CustomPaint with BudgetGaugePainter exists
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is BudgetGaugePainter),
      findsOneWidget,
    );

    expect(changedLimit, isNull);
  });

  testWidgets('drag gesture triggers update and calls onLimitChanged', (WidgetTester tester) async {
    double? changedLimit;

    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 500.0,
      maxBudget: 2000.0,
      onLimitChanged: (val) {
        changedLimit = val;
      },
    ));

    // Initial state check
    expect(find.text('\$2000'), findsOneWidget);

    // Get the center of the CustomPaint dial
    final finder = find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is BudgetGaugePainter);
    final center = tester.getCenter(finder);

    // Simulate drag start at center-right (e.g. center.x + 100, center.y)
    // and drag upward/around (polar coordinate movement)
    final gesture = await tester.startGesture(Offset(center.dx + 80, center.dy));
    await tester.pump();

    // Drag upward to change the angle
    await gesture.moveTo(Offset(center.dx, center.dy - 80));
    await tester.pump();

    // End gesture to trigger snap and onLimitChanged
    await gesture.up();
    await tester.pumpAndSettle();

    // The limit should have changed, and callback should be invoked
    expect(changedLimit, isNotNull);
    expect(changedLimit, isNot(2000.0));
  });

  testWidgets('handles Limit Exceeded state cleanly when spending matches or exceeds target', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 1500.0,
      maxBudget: 1200.0,
      onLimitChanged: (_) {},
    ));

    expect(find.text('Limit Exceeded'), findsOneWidget);
    expect(find.text('125% Utilized'), findsNothing);
  });

  testWidgets('tapping budget target opens manual input dialog, validates, and updates limit', (WidgetTester tester) async {
    double? changedLimit;

    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 500.0,
      maxBudget: 2000.0,
      onLimitChanged: (val) {
        changedLimit = val;
      },
    ));

    // Initially target is $2000
    expect(find.text('\$2000'), findsOneWidget);

    // Tap on the budget text to open the dialog
    await tester.tap(find.text('\$2000'));
    await tester.pumpAndSettle();

    // Verify dialog is open
    expect(find.text('Edit Budget Target'), findsOneWidget);
    expect(find.text('Save Target'), findsOneWidget);

    // Enter a new valid budget limit (e.g. 1500)
    await tester.enterText(find.byType(TextFormField), '1500');
    await tester.pumpAndSettle();

    // Tap Save
    await tester.tap(find.text('Save Target'));
    await tester.pumpAndSettle();

    // Dialog should close and limit should update with a spring animation
    expect(find.text('Edit Budget Target'), findsNothing);
    expect(changedLimit, 1500.0);
  });

  testWidgets('manual input dialog validates range strictly (> \$0) and accepts large limits', (WidgetTester tester) async {
    double? changedLimit;

    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 500.0,
      maxBudget: 2000.0,
      onLimitChanged: (val) {
        changedLimit = val;
      },
    ));

    // Tap on the budget text to open the dialog
    await tester.tap(find.text('\$2000'));
    await tester.pumpAndSettle();

    // Enter an invalid <= 0 limit (e.g. 0)
    await tester.enterText(find.byType(TextFormField), '0');
    await tester.pumpAndSettle();

    // Tap Save
    await tester.tap(find.text('Save Target'));
    await tester.pumpAndSettle();

    // Should display validation error and NOT close or update
    expect(find.text('Limit must be greater than \$0'), findsOneWidget);
    expect(changedLimit, isNull);

    // Enter a negative limit (e.g. -50)
    await tester.enterText(find.byType(TextFormField), '-50');
    await tester.pumpAndSettle();

    // Tap Save
    await tester.tap(find.text('Save Target'));
    await tester.pumpAndSettle();

    // Should still display validation error
    expect(find.text('Limit must be greater than \$0'), findsOneWidget);
    expect(changedLimit, isNull);

    // Enter a huge valid limit (e.g. 10000)
    await tester.enterText(find.byType(TextFormField), '10000');
    await tester.pumpAndSettle();

    // Tap Save
    await tester.tap(find.text('Save Target'));
    await tester.pumpAndSettle();

    // Dialog should close and callback should receive 10000.0
    expect(find.text('Edit Budget Target'), findsNothing);
    expect(changedLimit, 10000.0);
  });
}
