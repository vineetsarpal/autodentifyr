import 'package:autodentifyr/presentation/widgets/detection_stats_display.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    required int count,
    required double total,
    required int unpriced,
  }) => tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DetectionStatsDisplay(
          detectionCount: count,
          currentFps: 15,
          totalPriceEstimate: total,
          unpricedCount: unpriced,
        ),
      ),
    ),
  );

  testWidgets('says what the live total leaves out', (tester) async {
    await pump(tester, count: 2, total: 400, unpriced: 1);
    expect(find.text(r'$400'), findsOneWidget);
    expect(find.text('1 not priced'), findsOneWidget);

    await pump(tester, count: 1, total: 0, unpriced: 1);
    expect(find.text('Not priced'), findsOneWidget);
    expect(find.textContaining(r'$'), findsNothing);

    await pump(tester, count: 0, total: 0, unpriced: 0);
    expect(find.text(r'$0'), findsOneWidget);
    expect(find.textContaining('not priced'), findsNothing);
  });
}
