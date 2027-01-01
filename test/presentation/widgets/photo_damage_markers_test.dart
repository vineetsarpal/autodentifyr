import 'package:autodentifyr/presentation/widgets/photo_damage_markers.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const area = Size(390, 234);

  void expectSpaced(List<Offset> centers) {
    for (var a = 0; a < centers.length; a++) {
      expect(centers[a].dx, inInclusiveRange(16, area.width - 16));
      expect(centers[a].dy, inInclusiveRange(16, area.height - 16));
      for (var b = a + 1; b < centers.length; b++) {
        expect(
          (centers[a] - centers[b]).distance,
          greaterThanOrEqualTo(39.9),
          reason: 'markers ${a + 1} and ${b + 1}',
        );
      }
    }
  }

  test('a marker with room stays on its damage', () {
    expect(placeMarkers(const [Offset(100, 90), Offset(300, 90)], area, 32), [
      const Offset(100, 90),
      const Offset(300, 90),
    ]);
  });

  test('markers at the edge stay inside the photo', () {
    expectSpaced(placeMarkers(const [Offset.zero, Offset(390, 234)], area, 32));
  });

  test('markers on the same spot move apart', () {
    expectSpaced(
      placeMarkers(List.filled(8, const Offset(200, 100)), area, 32),
    );
    expectSpaced(placeMarkers(List.filled(4, Offset.zero), area, 32));
  });

  test('a photo too small for every marker still places them all inside', () {
    final centers = placeMarkers(
      List.filled(5, const Offset(10, 10)),
      const Size(40, 40),
      32,
    );
    expect(centers, hasLength(5));
    for (final center in centers) {
      expect(center.dx, inInclusiveRange(16, 24));
      expect(center.dy, inInclusiveRange(16, 24));
    }
  });
}
