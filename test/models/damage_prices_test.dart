import 'package:autodentifyr/models/damage_prices.dart';
import 'package:autodentifyr/models/photo_damage.dart';
import 'package:autodentifyr/presentation/controllers/camera_inference_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Photo Analysis and Live Detection use the same fixed prices', () {
    final live = CameraInferenceController();
    addTearDown(live.dispose);
    expect(damagePrices, hasLength(14));
    for (final MapEntry(key: type, value: price) in damagePrices.entries) {
      expect(
        PhotoDamage.fromDetection({'className': type}).estimate,
        price,
        reason: type,
      );
      expect(live.getPriceForLabel(type), price, reason: type);
    }
    expect(damagePrices['front-bumper-dent'], 400);
  });

  test('ignores letter case and never invents a price', () {
    expect(damagePriceOf('Headlight-Damage'), 350);
    expect(damagePriceOf('paint-chip'), isNull);
    expect(damagePriceOf(''), isNull);
  });
}
