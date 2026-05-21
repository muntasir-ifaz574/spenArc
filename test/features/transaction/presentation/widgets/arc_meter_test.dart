import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendarc/features/transaction/presentation/widgets/arc_meter.dart';
import 'package:spendarc/features/transaction/presentation/widgets/arc_meter_painter.dart';

void main() {
  Widget createWidgetUnderTest({
    required double currentSpending,
    required double maxBudget,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 300,
          height: 300,
          child: ArcMeter(
            currentSpending: currentSpending,
            maxBudget: maxBudget,
          ),
        ),
      ),
    );
  }

  testWidgets('renders all essential text labels when spending is within budget', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 750.0,
      maxBudget: 1500.0,
    ));

    // Verify static display labels exist
    expect(find.text('BUDGET SPENT'), findsOneWidget);
    expect(find.text('of \$1500'), findsOneWidget);

    // Verify dynamic utilization calculation displays correctly
    expect(find.text('50% Utilized'), findsOneWidget);

    // Check that we have a CustomPaint widget with ArcMeterPainter in the tree
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is ArcMeterPainter),
      findsOneWidget,
    );
  });

  testWidgets('handles Limit Exceeded state gracefully', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 1600.0,
      maxBudget: 1500.0,
    ));

    // Verify labels
    expect(find.text('BUDGET SPENT'), findsOneWidget);
    expect(find.text('of \$1500'), findsOneWidget);

    // Verify indicator changes to 'Limit Exceeded'
    expect(find.text('Limit Exceeded'), findsOneWidget);
    expect(find.text('107% Utilized'), findsNothing);
  });

  testWidgets('handles zero maximum budget elegantly without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      currentSpending: 100.0,
      maxBudget: 0.0,
    ));

    // Verify it treats utilization safely as 0% or limit exceeded depending on ratio
    expect(find.text('BUDGET SPENT'), findsOneWidget);
    expect(find.text('of \$0'), findsOneWidget);
  });

  testWidgets('CustomPainter shouldRepaint triggers correctly on state updates', (WidgetTester tester) async {
    const oldPainter = ArcMeterPainter(
      progress: 0.5,
      trackColor: Colors.grey,
      progressGradient: [Colors.blue, Colors.red],
      strokeWidth: 14.0,
    );

    const samePainter = ArcMeterPainter(
      progress: 0.5,
      trackColor: Colors.grey,
      progressGradient: [Colors.blue, Colors.red],
      strokeWidth: 14.0,
    );

    const differentPainter = ArcMeterPainter(
      progress: 0.6,
      trackColor: Colors.grey,
      progressGradient: [Colors.blue, Colors.red],
      strokeWidth: 14.0,
    );

    // shouldRepaint should be false for structurally equal delegates, true for differences
    expect(oldPainter.shouldRepaint(samePainter), isFalse);
    expect(oldPainter.shouldRepaint(differentPainter), isTrue);
  });
}
