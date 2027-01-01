import 'dart:ui' show Tristate;

import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/widgets/focused_finding_view.dart';
import 'package:autodentifyr/presentation/widgets/observation_evidence.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../fixtures/app_fonts.dart';

Capture _capture(String id) => Capture(
  id: id,
  source: CaptureSource.camera,
  localPath: '/evidence/$id.jpg',
  acceptedByProfileId: 'appraiser-1',
  acceptedAt: DateTime.utc(2026),
);

FindingEvidence _evidence(String number, double confidence) => (
  capture: _capture('capture-$number'),
  observation: DamageObservation(
    id: 'observation-$number',
    captureId: 'capture-$number',
    rawClass: 'dent',
    confidence: confidence,
    bounds: const ObservationBounds(left: .1, top: .2, width: .3, height: .4),
    modelIdentifier: 'test-model',
  ),
);

void main() {
  Future<List<String>> pump(
    WidgetTester tester, {
    String? damageType = 'front-bumper-dent',
    VehicleComponentId? component = VehicleComponentId.frontBumper,
    List<VehicleComponentId> likely = const [],
    List<FindingEvidence>? evidence,
    Capture? supportingCapture,
    Size size = const Size(390, 844),
    double textScale = 1,
  }) async {
    final calls = <String>[];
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
          bottomNavigationBar: FindingDecisionBar(
            findingId: 'finding-1',
            confirmLabel: 'Confirm and next',
            onNotDamage: () => calls.add('not damage'),
            onConfirm: () => calls.add('confirm'),
          ),
          body: SingleChildScrollView(
            child: FocusedFindingView(
              finding: DamageFinding.proposed(
                id: 'finding-1',
                observationIds: const ['observation-1'],
                supportingCaptureIds: const ['capture-1'],
                suggestedVehicleComponentId: component,
                suggestedDamageType: damageType,
              ),
              number: 1,
              total: 2,
              component: component,
              likelyComponents: likely,
              damageType: damageType,
              evidence: evidence ?? [_evidence('1', .7)],
              supportingCapture: supportingCapture,
              menu: const SizedBox.square(dimension: 48),
              onOpenEvidence: (_, observation) => calls.add(observation.id),
              onOpenCapture: (capture) => calls.add(capture.id),
              onOpenMap: () => calls.add('map'),
              onChooseComponent: (id) => calls.add(id.wireValue),
              onChooseDamageType: () => calls.add('damage type'),
            ),
          ),
        ),
      ),
    );
    return calls;
  }

  VehicleDamageDiagram diagram(WidgetTester tester) =>
      tester.widget(find.byType(VehicleDamageDiagram));

  testWidgets('asks one question and shows the photo, place and type', (
    tester,
  ) async {
    final calls = await pump(tester);
    expect(find.text('Is this a dent?'), findsOneWidget);
    expect(find.text('Finding 1 of 2, 70% confidence'), findsOneWidget);
    expect(find.byType(ObservationImageOverlay), findsOneWidget);
    expect(find.text('Front bumper'), findsOneWidget);
    expect(find.text('Front bumper dent'), findsOneWidget);
    expect(diagram(tester).damaged, {VehicleComponentId.frontBumper});
    expect(diagram(tester).numbered, VehicleComponentId.frontBumper);
    expect(diagram(tester).number, 1);

    await tester.tap(find.byTooltip('Enlarge photo'));
    for (final key in ['finding-map', 'focused-component']) {
      await tester.ensureVisible(find.byKey(Key(key)));
      await tester.tap(find.byKey(Key(key)));
    }
    await tester.ensureVisible(find.byKey(const Key('focused-damage-type')));
    await tester.tap(find.byKey(const Key('focused-damage-type')));
    expect(calls, ['observation-1', 'map', 'map', 'damage type']);
  });

  testWidgets('asks for what is missing instead of guessing', (tester) async {
    await pump(tester, damageType: null, component: null);
    expect(find.text('What damage is this?'), findsOneWidget);
    expect(find.text('Choose component'), findsOneWidget);
    expect(find.text('Add damage type'), findsOneWidget);
    expect(diagram(tester).damaged, isEmpty);
    expect(diagram(tester).numbered, isNull);
  });

  testWidgets('offers the likely parts and marks the picked one', (
    tester,
  ) async {
    const fenders = [
      VehicleComponentId.leftFrontFender,
      VehicleComponentId.rightFrontFender,
    ];
    final calls = await pump(tester, component: null, likely: fenders);
    expect(find.text('Which fender?'), findsOneWidget);
    expect(find.byKey(const Key('focused-component')), findsNothing);
    expect(find.bySemanticsLabel('Right front fender'), findsOneWidget);
    for (final answer in ['Right front', 'Another part']) {
      await tester.ensureVisible(find.text(answer));
      await tester.tap(find.text(answer));
    }
    expect(calls, ['right_front_fender', 'map']);

    List<String?> selected() => [
      for (final answer in [
        'Left front',
        'Right front',
        'Roof',
        'Another part',
      ])
        if (find.text(answer).evaluate().isNotEmpty &&
            tester.getSemantics(find.text(answer)).flagsCollection.isSelected ==
                Tristate.isTrue)
          answer,
    ];
    expect(selected(), isEmpty);

    await pump(tester, component: fenders.last, likely: fenders);
    expect(selected(), ['Right front']);
    expect(diagram(tester).damaged, {fenders.last});

    await pump(tester, component: VehicleComponentId.roof, likely: fenders);
    expect(selected(), ['Roof']);
    expect(find.text('Another part'), findsOneWidget);
  });

  testWidgets('doors are laid out like the car', (tester) async {
    for (final (size, scale) in [
      (const Size(412, 915), 1.0),
      (const Size(360, 740), 1.0),
      (const Size(320, 568), 2.0),
    ]) {
      await pump(
        tester,
        component: null,
        likely: const [
          VehicleComponentId.leftFrontDoor,
          VehicleComponentId.leftRearDoor,
          VehicleComponentId.rightFrontDoor,
          VehicleComponentId.rightRearDoor,
        ],
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      Rect door(String id) =>
          tester.getRect(find.byKey(Key('likely-component-${id}_door')));
      final leftFront = door('left_front');
      final rightFront = door('right_front');
      final leftRear = door('left_rear');
      final rightRear = door('right_rear');
      expect(rightFront.top, leftFront.top);
      expect(rightFront.width, moreOrLessEquals(leftFront.width));
      expect(rightFront.height, moreOrLessEquals(leftFront.height));
      expect(rightFront.left, greaterThan(leftFront.right));
      expect(leftRear.top, greaterThan(leftFront.bottom));
      expect(leftRear.left, leftFront.left);
      expect(rightRear.top, leftRear.top);
      expect(rightRear.left, moreOrLessEquals(rightFront.left));
    }
  });

  testWidgets('likely parts come before the car on a small phone', (
    tester,
  ) async {
    await pump(
      tester,
      component: null,
      likely: const [
        VehicleComponentId.leftHeadlight,
        VehicleComponentId.rightHeadlight,
      ],
      size: const Size(320, 568),
    );
    expect(find.text('Left').hitTestable(), findsOneWidget);
    expect(find.text('Right').hitTestable(), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('finding-map'))).dy,
      greaterThan(tester.getBottomLeft(find.text('Another part')).dy),
    );
  });

  testWidgets('works without a detection or without any photo', (tester) async {
    final calls = await pump(
      tester,
      evidence: const [],
      supportingCapture: _capture('capture-9'),
    );
    expect(find.text('Finding 1 of 2'), findsOneWidget);
    await tester.tap(find.byTooltip('Enlarge photo'));
    expect(calls, ['capture-9']);

    await pump(tester, evidence: const []);
    expect(find.text('No photo is available for this finding.'), findsOne);
    expect(find.byTooltip('Enlarge photo'), findsNothing);
    expect(find.text('Not damage').hitTestable(), findsOneWidget);
    expect(find.text('Confirm and next').hitTestable(), findsOneWidget);
  });

  testWidgets('every photo of a merged finding can be seen', (tester) async {
    final calls = await pump(
      tester,
      evidence: [_evidence('1', .7), _evidence('2', .9)],
    );
    expect(find.text('Finding 1 of 2, 70% confidence'), findsOneWidget);
    await tester.tap(find.text('Photo 2'));
    await tester.pump();
    expect(find.text('Finding 1 of 2, 90% confidence'), findsOneWidget);
    await tester.tap(find.byTooltip('Enlarge photo'));
    expect(calls, ['observation-2']);
  });

  testWidgets('fields sit beside the diagram, or below it when tight', (
    tester,
  ) async {
    Future<bool> beside(Size size, double scale) async {
      await pump(tester, size: size, textScale: scale);
      expect(tester.takeException(), isNull, reason: '$size at $scale');
      final car = tester.getRect(find.byKey(const Key('finding-map')));
      final field = tester.getRect(find.byKey(const Key('focused-component')));
      return field.left >= car.right;
    }

    expect(await beside(const Size(390, 844), 1), isTrue);
    expect(await beside(const Size(844, 390), 1), isTrue);
    expect(await beside(const Size(1024, 1366), 1), isTrue);
    expect(await beside(const Size(320, 568), 1), isFalse);
    expect(await beside(const Size(390, 844), 2), isFalse);
    expect(await beside(const Size(320, 568), 2), isFalse);
    expect(find.text('Confirm and next').hitTestable(), findsOneWidget);
  });
}
