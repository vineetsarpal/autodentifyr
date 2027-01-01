import 'package:autodentifyr/models/component_question.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('componentQuestion', () {
    test('names the part once when only the position differs', () {
      final fender = componentQuestion(const [
        VehicleComponentId.leftFrontFender,
        VehicleComponentId.rightFrontFender,
      ]);
      expect(fender.question, 'Which fender?');
      expect(fender.answers, ['Left front', 'Right front']);

      final panel = componentQuestion(const [
        VehicleComponentId.leftRearQuarterPanel,
        VehicleComponentId.rightRearQuarterPanel,
      ]);
      expect(panel.question, 'Which quarter panel?');
      expect(panel.answers, ['Left rear', 'Right rear']);

      final headlight = componentQuestion(const [
        VehicleComponentId.leftHeadlight,
        VehicleComponentId.rightHeadlight,
      ]);
      expect(headlight.question, 'Which headlight?');
      expect(headlight.answers, ['Left', 'Right']);
    });

    test('uses full names for different parts', () {
      final boot = componentQuestion(const [
        VehicleComponentId.trunkLid,
        VehicleComponentId.tailgate,
      ]);
      expect(boot.question, 'Which part?');
      expect(boot.answers, ['Trunk lid', 'Tailgate']);
    });
  });
}
