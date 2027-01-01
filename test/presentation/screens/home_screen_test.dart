import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/presentation/screens/home_screen.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/app_fonts.dart';

void main() {
  Future<void> pumpHome(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const HomeScreen(),
      ),
    );
  }

  testWidgets('quick detection precedes the new assessment workspace', (
    tester,
  ) async {
    await pumpHome(tester);

    final question = find.text('What would you like to do?');
    final photo = find.text('Analyze Photo');
    final live = find.text('Live Detection');
    final workspace = find.text('Assessment Workspace');
    expect(
      tester.getTopLeft(question).dy,
      lessThan(tester.getTopLeft(photo).dy),
    );
    expect(tester.getTopLeft(photo).dy, tester.getTopLeft(live).dy);
    expect(
      tester.getTopLeft(live).dy,
      lessThan(tester.getTopLeft(workspace).dy),
    );

    expect(find.text('BETA'), findsNothing);
    expect(find.text('QUICK DETECTION'), findsNothing);
    expect(find.text('PROFESSIONAL WORKFLOW'), findsNothing);
    expect(find.text('New'), findsOneWidget);
    expect(
      find.descendant(
        of: find.ancestor(of: workspace, matching: find.byType(InkWell)),
        matching: find.text('New'),
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Sign out'), findsOneWidget);
  });

  testWidgets('each choice is one labelled button and the car is decoration', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    await pumpHome(tester);
    for (final label in [
      'Analyze Photo',
      'Live Detection',
      'Assessment Workspace',
    ]) {
      expect(
        tester.getSemantics(find.bySemanticsLabel(RegExp('^$label'))),
        isSemantics(isButton: true, hasTapAction: true),
        reason: label,
      );
    }
    expect(
      tester
          .widget<VehicleDamageDiagram>(find.byType(VehicleDamageDiagram))
          .semanticLabel,
      isNull,
    );
    semantics.dispose();
  });

  testWidgets('a tall phone shows every choice without scrolling', (
    tester,
  ) async {
    await tester.runAsync(loadAppFonts);
    await pumpHome(tester);
    final panel = tester.getRect(
      find.ancestor(
        of: find.text('Assessment Workspace'),
        matching: find.byType(InkWell),
      ),
    );
    expect(panel.bottom, lessThanOrEqualTo(844));
    expect(panel.bottom, greaterThan(780));
  });

  for (final (name, size, scale) in [
    ('small phone with 200% text', const Size(320, 568), 2.0),
    ('small phone', const Size(320, 568), 1.0),
    ('landscape', const Size(844, 390), 1.0),
    ('tablet', const Size(1024, 1366), 1.0),
  ]) {
    testWidgets('$name keeps every choice reachable', (tester) async {
      await pumpHome(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull);
      for (final label in [
        'Analyze Photo',
        'Live Detection',
        'Assessment Workspace',
      ]) {
        await tester.ensureVisible(find.text(label));
        await tester.pump();
        expect(find.text(label).hitTestable(), findsOneWidget, reason: label);
      }
      if (scale > 1.3) {
        expect(
          tester.getTopLeft(find.text('Analyze Photo')).dy,
          lessThan(tester.getTopLeft(find.text('Live Detection')).dy),
        );
      }
    });
  }
}
