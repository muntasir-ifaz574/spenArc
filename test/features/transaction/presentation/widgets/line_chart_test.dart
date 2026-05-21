import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spendarc/features/transaction/presentation/widgets/line_chart.dart';
import 'package:spendarc/features/transaction/presentation/widgets/line_chart_painter.dart';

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
        body: SizedBox(
          width: 400,
          height: 250,
          child: LineChart(
            dataPoints: dataPoints,
            labels: labels,
          ),
        ),
      ),
    );
  }

  testWidgets('renders all axis labels and grid bounds correctly', (WidgetTester tester) async {
    final points = [15.0, 45.0, 20.0, 70.0, 30.0];
    final labels = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];

    await tester.pumpWidget(createWidgetUnderTest(
      dataPoints: points,
      labels: labels,
    ));

    // Verify day labels are shown
    for (final day in labels) {
      expect(find.text(day), findsOneWidget);
    }

    // Verify grid boundary totals (Min/Max spending values)
    expect(find.text('Max: \$70'), findsOneWidget);
    expect(find.text('Min: \$15'), findsOneWidget);

    // Verify that the LineChartPainter CustomPaint exists in the tree
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is LineChartPainter),
      findsOneWidget,
    );
  });

  testWidgets('renders fallback notice when data points list is empty', (WidgetTester tester) async {
    await tester.pumpWidget(createWidgetUnderTest(
      dataPoints: const [],
      labels: const [],
    ));

    expect(find.text('No sufficient records yet.'), findsOneWidget);
    expect(
      find.byWidgetPredicate((widget) => widget is CustomPaint && widget.painter is LineChartPainter),
      findsNothing,
    );
  });

  testWidgets('LineChartPainter shouldRepaint efficiency rules trigger correctly', (WidgetTester tester) async {
    const oldPainter = LineChartPainter(
      dataPoints: [10.0, 20.0],
      labels: ['A', 'B'],
      animationValue: 1.0,
      gridColor: Colors.grey,
      curveColor: Colors.blue,
      areaGradient: [Colors.blue, Colors.transparent],
    );

    const identicalPainter = LineChartPainter(
      dataPoints: [10.0, 20.0],
      labels: ['A', 'B'],
      animationValue: 1.0,
      gridColor: Colors.grey,
      curveColor: Colors.blue,
      areaGradient: [Colors.blue, Colors.transparent],
    );

    const differentPointsPainter = LineChartPainter(
      dataPoints: [10.0, 30.0],
      labels: ['A', 'B'],
      animationValue: 1.0,
      gridColor: Colors.grey,
      curveColor: Colors.blue,
      areaGradient: [Colors.blue, Colors.transparent],
    );

    const differentAnimPainter = LineChartPainter(
      dataPoints: [10.0, 20.0],
      labels: ['A', 'B'],
      animationValue: 0.8,
      gridColor: Colors.grey,
      curveColor: Colors.blue,
      areaGradient: [Colors.blue, Colors.transparent],
    );

    expect(oldPainter.shouldRepaint(identicalPainter), isFalse);
    expect(oldPainter.shouldRepaint(differentPointsPainter), isTrue);
    expect(oldPainter.shouldRepaint(differentAnimPainter), isTrue);
  });
}
