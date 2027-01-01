import 'dart:ui';

import 'package:autodentifyr/models/photo_damage.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PhotoDamage.fromDetection', () {
    test('reads the Android box format', () {
      final damage = PhotoDamage.fromDetection({
        'className': 'Front-bumper-dent',
        'confidence': .7,
        'x1_norm': .1,
        'y1_norm': .2,
        'x2_norm': .5,
        'y2_norm': .6,
      });
      expect(damage.name, 'Front bumper dent');
      expect(damage.confidence, .7);
      expect(damage.estimate, 400);
      expect(damage.box, const Rect.fromLTRB(.1, .2, .5, .6));
    });

    test('reads the nested box format and clamps it to the photo', () {
      final damage = PhotoDamage.fromDetection({
        'className': 'headlight-damage',
        'confidence': 1,
        'normalizedBox': {'left': -.1, 'top': 0, 'right': 1.2, 'bottom': .4},
      });
      expect(damage.estimate, 350);
      expect(damage.box, const Rect.fromLTRB(0, 0, 1, .4));
    });

    test('spells out shortened class names', () {
      String name(String raw) =>
          PhotoDamage.fromDetection({'className': raw}).name;
      expect(name('doorouter-dent'), 'Door outer dent');
      expect(name('quaterpanel-dent'), 'Quarter panel dent');
    });

    test('keeps an unknown, incomplete detection without inventing values', () {
      final damage = PhotoDamage.fromDetection({'className': 'paint-chip'});
      expect(damage.name, 'Paint chip');
      expect(damage.estimate, isNull);
      expect(damage.confidence, isNull);
      expect(damage.box, isNull);
      expect(PhotoDamage.fromDetection({'className': ''}).name, 'Unknown');
      expect(PhotoDamage.fromDetection({}).name, 'Unknown');
    });
  });
}
