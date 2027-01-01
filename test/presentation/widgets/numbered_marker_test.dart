import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/presentation/widgets/numbered_marker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app({required int number, double textScale = 1}) => MaterialApp(
    theme: AppTheme.light,
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Center(child: NumberedMarker(number: number)),
    ),
  );

  testWidgets('shows its number in a 32 px circle', (tester) async {
    await tester.pumpWidget(app(number: 2));
    expect(find.text('2'), findsOneWidget);
    expect(tester.getSize(find.byType(NumberedMarker)), const Size(32, 32));
  });

  testWidgets('grows with text so the number always fits', (tester) async {
    await tester.pumpWidget(app(number: 12, textScale: 2));
    expect(tester.getSize(find.byType(NumberedMarker)), const Size(64, 64));
    final number = tester.getRect(find.text('12'));
    final circle = tester.getRect(find.byType(NumberedMarker));
    expect(circle.contains(number.topLeft), isTrue);
    expect(circle.contains(number.bottomRight), isTrue);
    expect(tester.takeException(), isNull);
  });
}
