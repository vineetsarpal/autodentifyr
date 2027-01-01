import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/vehicle_component.dart';

final _start = DateTime.utc(2026, 9, 7, 15);

IntakeAssessment emptyAssessment({
  String id = 'assessment-1',
  String? label = 'Red hatchback',
}) => IntakeAssessment.create(
  id: id,
  vehicle: Vehicle(id: 'vehicle-$id', displayLabel: label),
  appraiserProfile: const AppraiserProfile(
    id: 'appraiser-1',
    displayName: 'Alex Appraiser',
  ),
  createdAt: _start,
);

/// One accepted photo with one detection, and nothing reviewed.
IntakeAssessment photographedAssessment({
  String id = 'assessment-1',
  String? label = 'Red hatchback',
  String rawClass = 'dent',
}) => emptyAssessment(id: id, label: label)
    .acceptCapture(
      Capture(
        id: 'capture-1',
        source: CaptureSource.camera,
        localPath: '/evidence/capture-1.jpg',
        acceptedByProfileId: 'appraiser-1',
        acceptedAt: _start,
      ),
    )
    .recordObservation(
      DamageObservation(
        id: 'observation-1',
        captureId: 'capture-1',
        rawClass: rawClass,
        confidence: .8,
        bounds: const ObservationBounds(
          left: .1,
          top: .2,
          width: .3,
          height: .4,
        ),
        modelIdentifier: 'test-model',
      ),
    );

DamageFinding proposedFinding(String id, VehicleComponentId? component) =>
    DamageFinding.proposed(
      id: id,
      observationIds: const ['observation-1'],
      supportingCaptureIds: const ['capture-1'],
      suggestedVehicleComponentId: component,
      suggestedDamageType: 'dent',
    );

DamageFinding reviewedFinding(
  String id,
  VehicleComponentId component,
  FindingReviewState state,
) => proposedFinding(
  id,
  component,
).reviewed(state: state, vehicleComponentId: component, damageType: 'dent');

IntakeAssessment withSeverity(IntakeAssessment assessment, String findingId) =>
    assessment.recordSeverity(
      SeverityAssessment(
        findingId: findingId,
        reviewedLevel: SeverityLevel.minor,
        evidenceCaptureIds: const ['capture-1'],
        reviewerProfileId: 'appraiser-1',
        reviewedAt: _start,
        reason: 'Localized',
      ),
    );

/// Photographed, no findings, estimate reviewed: only the final check is left.
IntakeAssessment undamagedAssessment({String id = 'assessment-1'}) =>
    photographedAssessment(id: id).recordEstimate(
      AssessmentEstimate(
        operations: const [],
        assumptions: const ['Only visible exterior damage was assessed.'],
        reviewedByProfileId: 'appraiser-1',
        reviewedAt: _start,
        sourceVersion: 'unsupported-pricing-v1',
      ),
    );

IntakeAssessment completedAssessment({String id = 'assessment-1'}) =>
    undamagedAssessment(id: id).complete(
      revisionId: 'revision-1',
      completedAt: _start,
      noVisibleDamageConfirmed: true,
    );
