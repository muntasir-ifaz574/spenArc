import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendarc/features/transaction/presentation/widgets/interactive_bezier_trend_chart.dart';
import 'package:spendarc/features/transaction/presentation/widgets/bezier_trend_chart_painter.dart';

void main() {
  Widget createWidgetUnderTest({
    required List<double> dataPoints,
    required List<String> labels,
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
            width: 400,
            height: 250,
            child: InteractiveBezierTrendChart(
              dataPoints: dataPoints,
              labels: labels,
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('renders min, max bounds and labels correctly', (WidgetTester tester) async {
    final points = [20.0, 50.0, 10.0, 80.0, 30.0];
    final labels = ['Wk -4', 'Wk -3', 'Wk -2', 'Wk -1', 'Current'];

    await tester.pumpWidget(createWidgetUnderTest(
      dataPoints: points,
      labels: labels,
    ));

    // Verify day labels are shown
    for (final label in labels) {
      expect(find.text(label), findsOneWidget);
    }

    // Verify grid bounds
    expect(find.text('Max: \$80'), findsOneWidget);
    expect(find.text('Min: \$10'), findsOneWidget);

    // Verify custom paint exists
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is BezierTrendChartPainter),
      findsOneWidget,
    );
  });

  testWidgets('renders empty records message when points are empty', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      dataPoints: const [],
      labels: const [],
    ));

    expect(find.text('No sufficient records yet.'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is BezierTrendChartPainter),
      findsNothing,
    );
  });

  testWidgets('touch gesture triggers hover tracking and resets on pan release', (WidgetTester tester) async {
    final points = [20.0, 50.0, 10.0, 80.0, 30.0];
    final labels = ['Wk -4', 'Wk -3', 'Wk -2', 'Wk -1', 'Current'];

    await tester.pumpWidget(createWidgetUnderTest(
      dataPoints: points,
      labels: labels,
    ));

    // Check initial state (not hovering)
    final finder = find.byType(InteractiveBezierTrendChart);
    final center = tester.getCenter(finder);

    // Get the CustomPaint widget before interaction
    final paintFinder = find.byWidgetPredicate(
      (widget) => widget is CustomPaint && widget.painter is BezierTrendChartPainter,
    );
    CustomPaint customPaint = tester.widget<CustomPaint>(paintFinder);
    BezierTrendChartPainter painter = customPaint.painter as BezierTrendChartPainter;

    expect(painter.activeTouchX, isNull);
    expect(painter.activeTouchY, isNull);

    // Start a hover gesture in the center of the widget
    final gesture = await tester.startGesture(center);
    await tester.pump();

    // Verify that painter now has active touch coordinates
    customPaint = tester.widget<CustomPaint>(paintFinder);
    painter = customPaint.painter as BezierTrendChartPainter;
    expect(painter.activeTouchX, isNotNull);
    expect(painter.activeTouchY, isNotNull);

    // Release gesture
    await gesture.up();
    await tester.pump();

    // Verify that painter coordinates have reset
    customPaint = tester.widget<CustomPaint>(paintFinder);
    painter = customPaint.painter as BezierTrendChartPainter;
    expect(painter.activeTouchX, isNull);
    expect(painter.activeTouchY, isNull);
  });
}
