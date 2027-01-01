import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/controllers/assessment_progress.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/sample_assessments.dart';

void main() {
  AssessmentStage? next(IntakeAssessment assessment) =>
      AssessmentProgress.fromAssessment(assessment).nextStage;
  final confirmed = photographedAssessment().addFinding(
    reviewedFinding(
      'finding-1',
      VehicleComponentId.hood,
      FindingReviewState.confirmed,
    ),
  );

  test('nextStage is the first stage that still needs work', () {
    expect(next(emptyAssessment()), AssessmentStage.evidence);
    expect(
      next(
        photographedAssessment().addFinding(proposedFinding('finding-1', null)),
      ),
      AssessmentStage.findings,
    );
    expect(next(confirmed), AssessmentStage.severity);
    expect(
      next(withSeverity(confirmed, 'finding-1')),
      AssessmentStage.estimate,
    );
    expect(next(undamagedAssessment()), AssessmentStage.finalReview);
    expect(next(completedAssessment()), isNull);
  });

  test('affectedComponents skips dismissed and unplaced findings', () {
    final assessment = confirmed
        .addFinding(
          proposedFinding('finding-2', VehicleComponentId.leftHeadlight),
        )
        .addFinding(
          reviewedFinding(
            'finding-3',
            VehicleComponentId.roof,
            FindingReviewState.dismissed,
          ),
        )
        .addFinding(proposedFinding('finding-4', null));
    expect(AssessmentProgress.fromAssessment(assessment).affectedComponents, {
      VehicleComponentId.hood,
      VehicleComponentId.leftHeadlight,
    });
  });
}
