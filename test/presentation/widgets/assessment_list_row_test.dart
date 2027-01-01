import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/widgets/assessment_list_row.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/app_fonts.dart';
import '../../fixtures/sample_assessments.dart';

void main() {
  final now = DateTime(2026, 9, 7, 18);

  Future<void> pump(
    WidgetTester tester,
    IntakeAssessment assessment, {
    String label = 'Red hatchback',
    Size size = const Size(390, 844),
    double textScale = 1,
    VoidCallback? onTap,
  }) async {
    await tester.runAsync(loadAppFonts);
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
        home: Scaffold(
          body: SingleChildScrollView(
            child: AssessmentListRow(
              assessment: assessment,
              vehicleLabel: label,
              now: now,
              onTap: onTap ?? () {},
            ),
          ),
        ),
      ),
    );
  }

  final damaged = photographedAssessment()
      .addFinding(proposedFinding('finding-1', VehicleComponentId.hood))
      .addFinding(proposedFinding('finding-2', null));

  testWidgets('shows the vehicle, its next step and where damage is', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    var taps = 0;
    await pump(tester, damaged, onTap: () => taps++);
    expect(find.text('Red hatchback'), findsOneWidget);
    expect(find.text('Review findings'), findsOneWidget);
    expect(find.textContaining('Updated'), findsOneWidget);
    expect(find.textContaining('Alex Appraiser'), findsNothing);
    expect(
      tester
          .widget<VehicleDamageDiagram>(find.byType(VehicleDamageDiagram))
          .damaged,
      {VehicleComponentId.hood},
    );
    expect(
      tester.getSemantics(find.byType(AssessmentListRow)),
      isSemantics(isButton: true, hasTapAction: true),
    );
    expect(
      find.bySemanticsLabel(RegExp('Red hatchback[^]*Damage: Hood')),
      findsOneWidget,
    );
    await tester.tap(find.byType(AssessmentListRow));
    expect(taps, 1);
    semantics.dispose();
  });

  testWidgets('names the next step or the final status', (tester) async {
    for (final (assessment, status) in [
      (emptyAssessment(), 'Capture evidence'),
      (undamagedAssessment(), 'Finish assessment'),
      (completedAssessment(), 'Completed'),
      (
        completedAssessment().voidAssessment(
          voidedAt: now,
          reason: 'Duplicate intake record.',
        ),
        'Voided',
      ),
    ]) {
      await pump(tester, assessment);
      expect(find.text(status), findsOneWidget, reason: status);
    }
  });

  testWidgets('says today for an assessment updated today', (tester) async {
    final updated = emptyAssessment().updatedAt.toLocal();
    Future<void> at(DateTime now) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AssessmentListRow(
            assessment: emptyAssessment(),
            vehicleLabel: 'Red hatchback',
            now: now,
            onTap: () {},
          ),
        ),
      ),
    );
    await at(DateTime(updated.year, updated.month, updated.day, 23, 59));
    expect(find.textContaining('Updated today at'), findsOneWidget);
    await at(DateTime(updated.year, updated.month, updated.day + 1));
    expect(find.textContaining('Updated today at'), findsNothing);
    expect(find.textContaining('Updated '), findsOneWidget);
  });

  testWidgets('a long label wraps at 200% text on a narrow phone', (
    tester,
  ) async {
    const label = 'White long-wheelbase delivery van with roof rack';
    await pump(
      tester,
      damaged,
      label: label,
      size: const Size(320, 568),
      textScale: 2,
    );
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.text(label)).height, greaterThan(100));

    await pump(tester, damaged, size: const Size(280, 568), textScale: 2);
    expect(
      isWordSplit(tester, find.text('Red hatchback'), 'hatchback'),
      isFalse,
    );
  });
}
