import 'dart:typed_data';

import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/models.dart' show SliderType;
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/bloc/auth/auth_bloc.dart';
import 'package:autodentifyr/presentation/controllers/assessment_completion_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_estimate_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_evidence_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_finding_review_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_severity_controller.dart';
import 'package:autodentifyr/presentation/controllers/assessment_workflow_controller.dart';
import 'package:autodentifyr/presentation/controllers/camera_inference_controller.dart';
import 'package:autodentifyr/presentation/screens/assessment_completion_screen.dart';
import 'package:autodentifyr/presentation/screens/assessment_estimate_screen.dart';
import 'package:autodentifyr/presentation/screens/assessment_evidence_screen.dart';
import 'package:autodentifyr/presentation/screens/assessment_finding_review_screen.dart';
import 'package:autodentifyr/presentation/screens/assessment_severity_screen.dart';
import 'package:autodentifyr/presentation/screens/assessment_workflow_screen.dart';
import 'package:autodentifyr/presentation/screens/home_screen.dart';
import 'package:autodentifyr/presentation/screens/login_screen.dart';
import 'package:autodentifyr/presentation/screens/single_image_screen.dart';
import 'package:autodentifyr/presentation/screens/vehicle_component_map_screen.dart';
import 'package:autodentifyr/presentation/widgets/camera_inference_body.dart';
import 'package:autodentifyr/services/assessment_estimate_source.dart';
import 'package:autodentifyr/services/assessment_evidence_service.dart';
import 'package:autodentifyr/services/assessment_repository.dart';
import 'package:autodentifyr/services/assessment_severity_source.dart';
import 'package:autodentifyr/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ultralytics_yolo/models/yolo_result.dart';

import 'sample_assessments.dart';

/// One screen of the app in a realistic state.
class AppScreen {
  const AppScreen(this.name, this.build, {this.open});

  final String name;
  final Future<Widget> Function() build;

  /// Steps from the built screen to the state to check, such as opening a form.
  final Future<void> Function(WidgetTester tester)? open;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  final target = find.byKey(Key(key));
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

final _now = DateTime.utc(2026, 9, 7, 18);

Future<InMemoryAssessmentRepository> _saved(
  List<IntakeAssessment> assessments,
) async {
  final repository = InMemoryAssessmentRepository();
  for (final assessment in assessments) {
    await repository.save(assessment);
  }
  return repository;
}

IntakeAssessment _confirmed() => photographedAssessment().addFinding(
  reviewedFinding(
    'finding-1',
    VehicleComponentId.leftFrontDoor,
    FindingReviewState.confirmed,
  ),
);

Future<Widget> _workflow() async {
  final repository = await _saved([
    photographedAssessment(),
    completedAssessment(id: 'assessment-2'),
  ]);
  Future<void> noop(BuildContext context, String id) async {}
  return AssessmentWorkflowScreen(
    controller: AssessmentWorkflowController(
      repository: repository,
      idGenerator: () => 'new',
      now: () => _now,
    ),
    openEvidence: noop,
    openFindings: noop,
    openEstimate: noop,
    openSeverity: noop,
    openCompletion: noop,
  );
}

Future<Widget> _evidence() async => AssessmentEvidenceScreen(
  controller: AssessmentEvidenceController(
    assessmentId: 'assessment-1',
    repository: await _saved([photographedAssessment()]),
    acquisitionService: _Acquisition(),
    inferenceService: _Inference(),
    fileStore: _Files(),
    idGenerator: () => 'capture-2',
    now: () => _now,
  ),
  onContinue: () {},
);

Future<Widget> _findings([String rawClass = 'dent']) async {
  var sequence = 0;
  return AssessmentFindingReviewScreen(
    controller: AssessmentFindingReviewController(
      assessmentId: 'assessment-1',
      repository: await _saved([photographedAssessment(rawClass: rawClass)]),
      idGenerator: () => 'generated-${++sequence}',
      now: () => _now,
    ),
    onContinue: () {},
  );
}

Future<Widget> _severity(IntakeAssessment assessment) async =>
    AssessmentSeverityScreen(
      controller: AssessmentSeverityController(
        assessmentId: 'assessment-1',
        repository: await _saved([assessment]),
        source: const UnavailableSeveritySuggestionSource(),
        now: () => _now,
      ),
      onContinue: () {},
    );

Future<Widget> _estimate() async => AssessmentEstimateScreen(
  controller: AssessmentEstimateController(
    assessmentId: 'assessment-1',
    repository: await _saved([withSeverity(_confirmed(), 'finding-1')]),
    source: const _EstimateSource(),
    idGenerator: () => 'override-1',
    now: () => _now,
  ),
  onContinue: () {},
);

Future<Widget> _completion(IntakeAssessment assessment) async =>
    AssessmentCompletionScreen(
      controller: AssessmentCompletionController(
        assessmentId: 'assessment-1',
        repository: await _saved([assessment]),
        idGenerator: () => 'revision-1',
        now: () => _now,
      ),
    );

/// Every screen people can reach, and the forms they fill in.
final appScreens = <AppScreen>[
  AppScreen(
    'login',
    () async => BlocProvider(
      create: (_) => AuthBloc(_SignedOut()),
      child: const LoginScreen(),
    ),
  ),
  AppScreen(
    'home',
    () async => BlocProvider(
      create: (_) => AuthBloc(_SignedOut()),
      child: const HomeScreen(),
    ),
  ),
  AppScreen(
    'photo',
    () async => SingleImageScreen(
      pickPhoto: () async => null,
      predict: (_) async => const {},
    ),
  ),
  AppScreen('live camera', () async => const _LiveCamera()),
  AppScreen(
    'live camera confidence',
    () async => const _LiveCamera(showSlider: true),
  ),
  AppScreen('assessment list', _workflow),
  AppScreen(
    'new assessment form',
    _workflow,
    open: (tester) async {
      await tester.tap(find.text('New assessment'));
      await tester.pumpAndSettle();
    },
  ),
  AppScreen(
    'one assessment',
    _workflow,
    open: (tester) async {
      await tester.tap(find.text('Red hatchback').first);
      await tester.pumpAndSettle();
    },
  ),
  AppScreen('evidence', _evidence),
  AppScreen(
    'evidence just taken',
    _evidence,
    open: (tester) async {
      await tester.tap(find.byKey(const Key('import-image')));
      await tester.pumpAndSettle();
    },
  ),
  AppScreen('finding review', _findings),
  AppScreen(
    'finding review form',
    _findings,
    open: (tester) async {
      await tester.tap(find.byTooltip('More finding actions'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Review details'));
      await tester.pumpAndSettle();
    },
  ),
  AppScreen('finding review likely parts', () => _findings('doorouter-dent')),
  AppScreen(
    'finding review part picked',
    () => _findings('fender-dent'),
    open: (tester) => tapKey(tester, 'likely-component-right_front_fender'),
  ),
  AppScreen(
    'finding review damage types',
    () => _findings('fender-dent'),
    open: (tester) => tapKey(tester, 'focused-damage-type'),
  ),
  AppScreen(
    'vehicle map',
    () async => const VehicleComponentMapScreen(
      items: [],
      initialComponent: VehicleComponentId.leftFrontDoor,
      suggestedComponents: [
        VehicleComponentId.leftFrontDoor,
        VehicleComponentId.rightFrontDoor,
      ],
      suggestionConfidence: .7,
    ),
  ),
  AppScreen(
    'vehicle map returning on tap',
    () async => const VehicleComponentMapScreen(items: [], returnOnTap: true),
  ),
  AppScreen('severity', () => _severity(_confirmed())),
  AppScreen(
    'severity reviewed',
    () => _severity(withSeverity(_confirmed(), 'finding-1')),
  ),
  AppScreen(
    'severity form',
    () => _severity(_confirmed()),
    open: (tester) => tapKey(tester, 'review-severity-finding-1'),
  ),
  AppScreen('estimate before calculating', _estimate),
  AppScreen(
    'estimate',
    _estimate,
    open: (tester) => tapKey(tester, 'recalculate-estimate'),
  ),
  AppScreen(
    'estimate form',
    _estimate,
    open: (tester) async {
      await tapKey(tester, 'recalculate-estimate');
      await tapKey(tester, 'override-repair-door');
    },
  ),
  AppScreen(
    'finish assessment',
    () => _completion(withSeverity(_confirmed(), 'finding-1')),
  ),
  AppScreen('finished assessment', () => _completion(completedAssessment())),
];

/// Shows [screen] at [size], with text enlarged by [textScale].
Future<void> pumpAppScreen(
  WidgetTester tester,
  AppScreen screen, {
  required Size size,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final home = await screen.build();
  await tester.pumpWidget(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(
          context,
        ).copyWith(textScaler: TextScaler.linear(textScale)),
        child: child!,
      ),
      home: home,
    ),
  );
  await tester.pumpAndSettle();
  await screen.open?.call(tester);
}

class _LiveCamera extends StatefulWidget {
  const _LiveCamera({this.showSlider = false});

  final bool showSlider;

  @override
  State<_LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<_LiveCamera> {
  final _controller = CameraInferenceController();

  @override
  void initState() {
    super.initState();
    _controller.onDetectionResults([
      YOLOResult(
        classIndex: 0,
        className: 'bonnet-dent',
        confidence: .9,
        boundingBox: const Rect.fromLTWH(1, 1, 20, 20),
        normalizedBox: const Rect.fromLTWH(.2, .4, .3, .2),
      ),
    ]);
    if (widget.showSlider) _controller.toggleSlider(SliderType.confidence);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(title: const Text('Live Detection')),
    body: CameraInferenceBody(
      controller: _controller,
      rebuildKey: 0,
      isLandscape: MediaQuery.orientationOf(context) == Orientation.landscape,
      captureKey: GlobalKey(),
      onCapture: () {},
      capturedImageBuilder: (_) => const SizedBox.shrink(),
    ),
  );
}

class _SignedOut implements AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) => invocation.memberName == #user
      ? const Stream<Never>.empty()
      : super.noSuchMethod(invocation);
}

class _Acquisition implements EvidenceAcquisitionService {
  @override
  Future<EvidenceAcquisitionResult> acquire(CaptureSource source) async =>
      EvidenceAcquired(
        AcquiredEvidence(
          bytes: Uint8List.fromList([1]),
          source: source,
          orientation: CaptureOrientation.landscape,
          capturedAt: _now,
          fileExtension: 'jpg',
        ),
      );
}

class _Inference implements EvidenceInferenceService {
  @override
  Future<EvidenceInferenceResult> analyze(Uint8List bytes) async =>
      EvidenceInferenceResult(
        annotatedImageBytes: bytes,
        observations: const [],
      );
}

class _Files implements EvidenceFileStore {
  @override
  Future<void> delete(String localPath) async {}

  @override
  Future<String> save({
    required String assessmentId,
    required String captureId,
    required String fileExtension,
    required Uint8List bytes,
  }) async => '/evidence/$captureId.$fileExtension';
}

class _EstimateSource implements AssessmentEstimateSource {
  const _EstimateSource();

  @override
  String get version => 'test-source-v1';

  @override
  bool get supportsNumericPricing => true;

  @override
  Future<List<SuggestedRepairOperation>> suggestOperations(
    List<DamageFinding> confirmedFindings,
  ) async => const [
    SuggestedRepairOperation(
      operationId: 'repair-door',
      findingId: 'finding-1',
      description: 'Repair left front door',
    ),
  ];
}
