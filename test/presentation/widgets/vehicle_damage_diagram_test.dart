import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_damage_diagram.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_findings_map_geometry.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget app(VehicleDamageDiagram diagram) => MaterialApp(
    theme: AppTheme.light,
    home: Center(child: SizedBox(width: 125, height: 270, child: diagram)),
  );

  CustomPaint paintOf(WidgetTester tester) => tester.widget<CustomPaint>(
    find.descendant(
      of: find.byType(VehicleDamageDiagram),
      matching: find.byType(CustomPaint),
    ),
  );

  test('the top view places every component on its correct side', () {
    final geometry = VehicleMapGeometry.forView(VehicleView.top);
    final middle = geometry.size.width / 2;
    final centers = {
      for (final part in geometry.parts)
        part.componentId: part.path.getBounds().center.dx,
    };
    expect(centers.keys.toSet(), VehicleComponentId.values.toSet());
    for (final MapEntry(:key, :value) in centers.entries) {
      if (key.wireValue.startsWith('left_')) {
        expect(value, lessThan(middle), reason: key.wireValue);
      } else if (key.wireValue.startsWith('right_')) {
        expect(value, greaterThan(middle), reason: key.wireValue);
      }
    }
  });

  testWidgets('repaints only when the damage changes', (tester) async {
    await tester.pumpWidget(
      app(const VehicleDamageDiagram(damaged: {VehicleComponentId.hood})),
    );
    final first = paintOf(tester).painter!;
    await tester.pumpWidget(
      app(
        VehicleDamageDiagram(
          damaged: {
            ...[VehicleComponentId.hood],
          },
        ),
      ),
    );
    final same = paintOf(tester).painter!;
    expect(same.shouldRepaint(first), isFalse);
    await tester.pumpWidget(
      app(const VehicleDamageDiagram(damaged: {VehicleComponentId.roof})),
    );
    expect(paintOf(tester).painter!.shouldRepaint(same), isTrue);
  });

  testWidgets('puts the number on the component it marks', (tester) async {
    await tester.pumpWidget(
      app(
        const VehicleDamageDiagram(
          damaged: {VehicleComponentId.rightHeadlight},
          numbered: VehicleComponentId.rightHeadlight,
          number: 2,
        ),
      ),
    );
    final marker = tester.getCenter(find.text('2'));
    final diagram = tester.getRect(find.byType(VehicleDamageDiagram));
    expect(marker.dx, greaterThan(diagram.center.dx));
    expect(marker.dy, lessThan(diagram.top + diagram.height / 4));
  });

  testWidgets('is read aloud only when it has a label', (tester) async {
    final semantics = tester.ensureSemantics();
    await tester.pumpWidget(
      app(const VehicleDamageDiagram(semanticLabel: 'Damage: Hood')),
    );
    expect(find.bySemanticsLabel('Damage: Hood'), findsOneWidget);
    await tester.pumpWidget(
      app(
        const VehicleDamageDiagram(
          numbered: VehicleComponentId.hood,
          number: 1,
        ),
      ),
    );
    expect(find.bySemanticsLabel('1'), findsNothing);
    semantics.dispose();
  });
}
