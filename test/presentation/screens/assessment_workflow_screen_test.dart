import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/presentation/controllers/assessment_workflow_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_progress.dart';
import 'package:autodentifyr/presentation/screens/assessment_workflow_screen.dart';
import 'package:autodentifyr/services/assessment_repository.dart';

import '../../fixtures/app_fonts.dart';
import '../../fixtures/sample_assessments.dart';
import 'fail_next_assessment_save_repository.dart';

void main() {
  group('AssessmentWorkflowScreen', () {
    testWidgets('shows a full legacy human-entered Vehicle ID', (tester) async {
      final repository = InMemoryAssessmentRepository();
      await repository.save(
        IntakeAssessment.create(
          id: 'assessment-legacy',
          vehicle: const Vehicle(id: 'UX-PIXEL-0914'),
          appraiserProfile: const AppraiserProfile(
            id: 'appraiser-legacy',
            displayName: 'Legacy Appraiser',
          ),
          createdAt: DateTime.utc(2026, 9, 14),
        ),
      );
      final controller = AssessmentWorkflowController(
        repository: repository,
        idGenerator: () => 'unused',
        now: () => DateTime.utc(2026, 9, 16),
      );
      Future<void> noop(BuildContext context, String id) async {}

      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentWorkflowScreen(
            controller: controller,
            openEvidence: noop,
            openFindings: noop,
            openEstimate: noop,
            openSeverity: noop,
            openCompletion: noop,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('UX-PIXEL-0914'), findsOneWidget);
      expect(find.text('Vehicle XEL-0914'), findsNothing);
    });

    testWidgets(
      'reuses selected Vehicle and Appraiser Profile without typing IDs',
      (tester) async {
        tester.view.physicalSize = const Size(393, 851);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final repository = InMemoryAssessmentRepository();
        var sequence = 0;
        final controller = AssessmentWorkflowController(
          repository: repository,
          idGenerator: () => 'generated-${++sequence}',
          now: () => DateTime.utc(2026, 9, 15, sequence),
        );
        Future<void> noop(BuildContext context, String id) async {}
        await tester.pumpWidget(
          MaterialApp(
            home: AssessmentWorkflowScreen(
              controller: controller,
              openEvidence: noop,
              openFindings: noop,
              openEstimate: noop,
              openSeverity: noop,
              openCompletion: noop,
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('new-assessment')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('vehicle-display-label')),
          'Blue hatchback',
        );
        await tester.enterText(
          find.byKey(const Key('appraiser-name')),
          'Alex Appraiser',
        );
        await tester.tap(find.byKey(const Key('start-assessment')));
        await tester.pumpAndSettle();
        final first = controller.state.assessments.single;
        expect(first.vehicle.id, startsWith('vehicle-'));
        expect(first.appraiserProfile.id, startsWith('appraiser-'));

        await tester.pageBack();
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('new-assessment')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Existing vehicle'));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('start-assessment')));
        await tester.pumpAndSettle();
        expect(find.text('Select a Vehicle.'), findsOneWidget);
        expect(find.text('Alex Appraiser'), findsOneWidget);
        await tester.tap(find.byKey(const Key('vehicle-selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Blue hatchback').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('appraiser-selector')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Alex Appraiser').last);
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('start-assessment')));
        await tester.pumpAndSettle();
        final records = await repository.list();
        expect(records.length, 2);
        expect(records.map((record) => record.vehicle.id).toSet(), {
          first.vehicle.id,
        });
        expect(records.map((record) => record.appraiserProfile.id).toSet(), {
          first.appraiserProfile.id,
        });
      },
    );
    testWidgets('required errors and save failure retain assessment input', (
      tester,
    ) async {
      final repository = FailNextAssessmentSaveRepository(
        InMemoryAssessmentRepository(),
      );
      final controller = AssessmentWorkflowController(
        repository: repository,
        idGenerator: () => 'assessment-1',
        now: () => DateTime.utc(2026, 9, 9, 20),
      );
      Future<void> noop(BuildContext context, String id) async {}
      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentWorkflowScreen(
            controller: controller,
            openEvidence: noop,
            openFindings: noop,
            openEstimate: noop,
            openSeverity: noop,
            openCompletion: noop,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('new-assessment')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('start-assessment')));
      await tester.pumpAndSettle();
      expect(find.text('Appraiser name is required.'), findsOneWidget);
      expect(
        find.widgetWithText(AlertDialog, 'New assessment'),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const Key('vehicle-display-label')),
        'Blue hatchback',
      );
      await tester.enterText(
        find.byKey(const Key('appraiser-name')),
        'Alex Appraiser',
      );
      repository.failNextSave = true;
      await tester.tap(find.byKey(const Key('start-assessment')));
      await tester.pumpAndSettle();
      expect(
        find.text('Device storage is temporarily unavailable.'),
        findsWidgets,
      );
      expect(
        find.widgetWithText(AlertDialog, 'New assessment'),
        findsOneWidget,
      );
      expect(find.text('Blue hatchback'), findsOneWidget);

      await tester.tap(find.byKey(const Key('start-assessment')));
      await tester.pumpAndSettle();
      expect(find.text('New assessment'), findsNothing);
      expect(find.text('Blue hatchback'), findsOneWidget);
    });
    testWidgets('creates a Draft and opens every assessment stage', (
      tester,
    ) async {
      final openedStages = <String>[];
      final controller = AssessmentWorkflowController(
        repository: InMemoryAssessmentRepository(),
        idGenerator: () => 'assessment-1',
        now: () => DateTime.utc(2026, 9, 9, 20),
      );
      Future<void> openStage(
        BuildContext context,
        String assessmentId,
        String stage,
      ) async {
        openedStages.add('$stage:$assessmentId');
      }

      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentWorkflowScreen(
            controller: controller,
            openEvidence: (context, id) => openStage(context, id, 'evidence'),
            openFindings: (context, id) => openStage(context, id, 'findings'),
            openEstimate: (context, id) => openStage(context, id, 'estimate'),
            openSeverity: (context, id) => openStage(context, id, 'severity'),
            openCompletion: (context, id) =>
                openStage(context, id, 'completion'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('new-assessment')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('vehicle-display-label')),
        'Blue hatchback',
      );
      await tester.enterText(find.byKey(const Key('vehicle-vin')), 'VIN-1');
      await tester.enterText(
        find.byKey(const Key('appraiser-name')),
        'Alex Appraiser',
      );
      await tester.tap(find.byKey(const Key('start-assessment')));
      await tester.pumpAndSettle();

      expect(find.text('Blue hatchback'), findsOneWidget);
      expect(find.textContaining('Draft'), findsOneWidget);
      expect(find.byKey(const Key('open-evidence')), findsOneWidget);
      for (final entry in const [
        ('open-evidence', 'evidence'),
        ('open-findings', 'findings'),
        ('open-estimate', 'estimate'),
        ('open-severity', 'severity'),
        ('open-completion', 'completion'),
      ]) {
        await tester.ensureVisible(find.byKey(Key(entry.$1)));
        await tester.tap(find.byKey(Key(entry.$1)));
        await tester.pumpAndSettle();
        expect(openedStages, contains('${entry.$2}:assessment-1'));
      }
    });

    testWidgets(
      'Continue visits the ordered stages without returning to list',
      (tester) async {
        final visited = <AssessmentStage>[];
        final controller = AssessmentWorkflowController(
          repository: InMemoryAssessmentRepository(),
          idGenerator: () => 'assessment-guided',
          now: () => DateTime.utc(2026, 9, 15, 12),
        );
        Future<void> noop(BuildContext context, String id) async {}
        await tester.pumpWidget(
          MaterialApp(
            home: AssessmentWorkflowScreen(
              controller: controller,
              openEvidence: noop,
              openFindings: noop,
              openSeverity: noop,
              openEstimate: noop,
              openCompletion: noop,
              openGuidedStage: (context, id, stage) async {
                visited.add(stage);
                expect(id, 'assessment-guided');
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('new-assessment')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const Key('vehicle-display-label')),
          'Blue hatchback',
        );
        await tester.enterText(
          find.byKey(const Key('appraiser-name')),
          'Alex Appraiser',
        );
        await tester.tap(find.byKey(const Key('start-assessment')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('open-evidence')), findsOneWidget);
        expect(find.textContaining('0 of 5 stages ready'), findsOneWidget);
        expect(find.textContaining('Add evidence first'), findsWidgets);
        expect(
          find.textContaining('outstanding before completion'),
          findsOneWidget,
        );
        await tester.tap(find.byKey(const Key('open-evidence')));
        await tester.pumpAndSettle();
        expect(visited, AssessmentStage.values);
        expect(find.byKey(const Key('open-evidence')), findsOneWidget);
      },
    );

    testWidgets('cancels deletion safely and deletes after confirmation', (
      tester,
    ) async {
      final repository = InMemoryAssessmentRepository();
      await repository.save(
        IntakeAssessment.create(
          id: 'assessment-delete',
          vehicle: const Vehicle(
            id: 'vehicle-delete',
            displayLabel: 'Blue hatchback',
          ),
          appraiserProfile: const AppraiserProfile(
            id: 'appraiser-delete',
            displayName: 'Alex Appraiser',
          ),
          createdAt: DateTime.utc(2026, 9, 16),
        ),
      );
      final controller = AssessmentWorkflowController(
        repository: repository,
        idGenerator: () => 'unused',
        now: () => DateTime.utc(2026, 9, 16),
      );
      Future<void> noop(BuildContext context, String id) async {}
      await tester.pumpWidget(
        MaterialApp(
          home: AssessmentWorkflowScreen(
            controller: controller,
            openEvidence: noop,
            openFindings: noop,
            openEstimate: noop,
            openSeverity: noop,
            openCompletion: noop,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('assessment-assessment-delete')),
      );
      await tester.tap(find.byKey(const Key('assessment-assessment-delete')));
      await tester.pumpAndSettle();
      expect(find.text('Blue hatchback'), findsOneWidget);
      expect(find.text('Intake Assessment unavailable.'), findsNothing);
      await tester.drag(find.byType(ListView).last, const Offset(0, -500));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('delete-assessment')), findsOneWidget);
      await tester.tap(find.byKey(const Key('delete-assessment')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(
        find.textContaining('Delete the Draft assessment'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Exported Reports and backups are unaffected.'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('delete-cancel')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('delete-assessment')), findsOneWidget);
      expect(await repository.findById('assessment-delete'), isNotNull);

      await tester.tap(find.byKey(const Key('delete-assessment')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('delete-confirm')));
      await tester.pumpAndSettle();

      expect(await repository.findById('assessment-delete'), isNull);
      expect(find.text('Blue hatchback'), findsNothing);
      expect(find.text('No assessments yet'), findsOneWidget);
    });

    testWidgets(
      'offers deliberate historical deletion warnings for Completed and Voided records',
      (tester) async {
        final historicalRecords = [
          _completed('assessment-completed'),
          _completed('assessment-voided').voidAssessment(
            voidedAt: DateTime.utc(2026, 9, 16, 1),
            reason: 'Duplicate intake record.',
          ),
        ];
        final repository = InMemoryAssessmentRepository();
        for (final historical in historicalRecords) {
          await repository.save(historical);
        }
        final controller = AssessmentWorkflowController(
          repository: repository,
          idGenerator: () => 'unused',
          now: () => DateTime.utc(2026, 9, 16),
        );
        Future<void> noop(BuildContext context, String id) async {}
        await tester.pumpWidget(
          MaterialApp(
            home: AssessmentWorkflowScreen(
              controller: controller,
              openEvidence: noop,
              openFindings: noop,
              openEstimate: noop,
              openSeverity: noop,
              openCompletion: noop,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        for (final historical in historicalRecords) {
          await tester.tap(find.byKey(Key('assessment-${historical.id}')));
          await tester.pumpAndSettle();
          await tester.drag(find.byType(ListView), const Offset(0, -500));
          await tester.pumpAndSettle();
          await tester.ensureVisible(
            find.byKey(const Key('delete-assessment')),
          );
          await tester.tap(find.byKey(const Key('delete-assessment')));
          await tester.pumpAndSettle();

          expect(find.text('Delete historical assessment?'), findsOneWidget);
          expect(
            find.textContaining(
              'Permanently delete the ${historical.status == IntakeAssessmentStatus.completed ? 'Completed' : 'Voided'} Intake Assessment for',
            ),
            findsOneWidget,
          );
          expect(
            find.textContaining('all completed revisions and audit history'),
            findsOneWidget,
          );
          expect(
            find.textContaining('Exported Reports and backups are unaffected.'),
            findsOneWidget,
          );
          await tester.tap(find.byKey(const Key('delete-cancel')));
          await tester.pumpAndSettle();
          expect(await repository.findById(historical.id), historical);

          await tester.tap(find.byKey(const Key('delete-assessment')));
          await tester.pumpAndSettle();
          await tester.tap(find.byKey(const Key('delete-confirm')));
          await tester.pumpAndSettle();
          expect(await repository.findById(historical.id), isNull);
        }
      },
    );
  });
  group('Assessment list', () {
    Future<void> noop(BuildContext context, String id) async {}

    Future<void> pumpList(
      WidgetTester tester,
      AssessmentRepository repository, {
      Size size = const Size(390, 844),
      double textScale = 1,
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
          home: AssessmentWorkflowScreen(
            controller: AssessmentWorkflowController(
              repository: repository,
              idGenerator: () => 'unused',
              now: () => DateTime.utc(2026, 9, 16),
            ),
            openEvidence: noop,
            openFindings: noop,
            openEstimate: noop,
            openSeverity: noop,
            openCompletion: noop,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('counts assessments and keeps the appraiser one tap away', (
      tester,
    ) async {
      final repository = InMemoryAssessmentRepository();
      await repository.save(emptyAssessment(id: 'a'));
      await repository.save(emptyAssessment(id: 'b', label: 'Grey sedan'));
      await pumpList(tester, repository);
      expect(find.text('2 assessments'), findsOneWidget);
      expect(find.textContaining('Alex Appraiser'), findsNothing);
      await tester.tap(find.text('Grey sedan'));
      await tester.pumpAndSettle();
      expect(find.text('Appraiser: Alex Appraiser'), findsOneWidget);
    });

    testWidgets('an empty list explains how to start', (tester) async {
      await pumpList(tester, InMemoryAssessmentRepository());
      expect(find.text('No assessments yet'), findsOneWidget);
      expect(find.textContaining('saved on this device'), findsOneWidget);
      final button = tester.getSize(find.byKey(const Key('new-assessment')));
      expect(button.width, 350);
      expect(button.height, greaterThanOrEqualTo(48));
    });

    testWidgets('a failed load is not shown as an empty list', (tester) async {
      final repository = _FailsOnce();
      await pumpList(tester, repository);
      expect(find.text('No assessments yet'), findsNothing);
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('No assessments yet'), findsOneWidget);
    });

    for (final (size, scale) in [
      (const Size(320, 568), 2.0),
      (const Size(844, 390), 1.0),
      (const Size(1024, 1366), 1.0),
    ]) {
      testWidgets('fits $size at ${scale}x text', (tester) async {
        final repository = InMemoryAssessmentRepository();
        for (var i = 0; i < 8; i++) {
          await repository.save(emptyAssessment(id: 'a$i', label: 'Car $i'));
        }
        await pumpList(tester, repository, size: size, textScale: scale);
        expect(tester.takeException(), isNull);
        expect(
          isWordSplit(tester, find.text('8 assessments'), 'assessments'),
          isFalse,
        );
        await tester.scrollUntilVisible(
          find.byKey(const Key('assessment-a0')),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        final button = find.byKey(const Key('new-assessment'));
        expect(button.hitTestable(), findsOneWidget);
      });
    }
  });
}

class _FailsOnce extends InMemoryAssessmentRepository {
  var _failed = false;

  @override
  Future<List<IntakeAssessment>> list() {
    if (_failed) return super.list();
    _failed = true;
    throw StateError('Device storage is temporarily unavailable.');
  }
}

IntakeAssessment _completed(String id) =>
    IntakeAssessment.create(
          id: id,
          vehicle: const Vehicle(
            id: 'vehicle-historical',
            displayLabel: 'Blue hatchback',
          ),
          appraiserProfile: const AppraiserProfile(
            id: 'appraiser-historical',
            displayName: 'Alex Appraiser',
          ),
          createdAt: DateTime.utc(2026, 9, 16),
        )
        .acceptCapture(
          Capture(
            id: 'capture-historical',
            source: CaptureSource.import,
            localPath: '/evidence/capture-historical.jpg',
            acceptedByProfileId: 'appraiser-historical',
            acceptedAt: DateTime.utc(2026, 9, 16, 0, 1),
          ),
        )
        .recordEstimate(
          AssessmentEstimate(
            operations: [],
            assumptions: ['Only visible exterior damage was assessed.'],
            reviewedByProfileId: 'appraiser-historical',
            reviewedAt: DateTime.utc(2026, 9, 16, 0, 2),
            sourceVersion: 'unsupported-pricing-v1',
          ),
        )
        .complete(
          revisionId: 'revision-historical',
          completedAt: DateTime.utc(2026, 9, 16, 0, 3),
          noVisibleDamageConfirmed: true,
        );
