import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as image;

void main() {
  image.Image read(String path) =>
      image.decodePng(File(path).readAsBytesSync())!;

  group('App icon artwork', () {
    test('the background runs to every edge with no frame', () {
      final icon = read('assets/app_icon.png');
      expect((icon.width, icon.height), (1024, 1024));

      // Walk in from each edge, clear of the car. A rim is a sudden step.
      for (var along = 0; along < 1024; along += 32) {
        for (final (x, y, dx, dy) in [
          (along, 0, 0, 1),
          (along, 1023, 0, -1),
          (0, along, 1, 0),
          (1023, along, -1, 0),
        ]) {
          for (var step = 0; step < 40; step++) {
            final a = icon.getPixel(x + dx * step, y + dy * step);
            final b = icon.getPixel(x + dx * (step + 1), y + dy * (step + 1));
            expect(a.a, 255);
            for (final (from, to) in [(a.r, b.r), (a.g, b.g), (a.b, b.b)]) {
              expect((from - to).abs(), lessThanOrEqualTo(4));
            }
          }
        }
      }
    });

    test('the foreground is the same size and clear around the edge', () {
      final mark = read('assets/app_icon_foreground.png');
      expect((mark.width, mark.height), (1024, 1024));
      for (var along = 0; along < 1024; along += 8) {
        for (final (x, y) in [
          (along, 0),
          (along, 1023),
          (0, along),
          (1023, along),
        ]) {
          expect(mark.getPixel(x, y).a, 0);
        }
      }
    });
  });
}
