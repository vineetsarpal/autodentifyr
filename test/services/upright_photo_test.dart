import 'dart:typed_data';

import 'package:autodentifyr/services/upright_photo.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  /// A 40x20 photo whose left half is red and right half is blue.
  Uint8List photo({int? orientation}) {
    final image = img.Image(width: 40, height: 20);
    for (final pixel in image) {
      pixel.x < 20 ? pixel.setRgb(255, 0, 0) : pixel.setRgb(0, 0, 255);
    }
    if (orientation != null) image.exif.imageIfd.orientation = orientation;
    return img.encodeJpg(image, quality: 100);
  }

  test('turns a tagged photo upright and clears the tag', () {
    final upright = uprightPhoto(photo(orientation: 6));
    final decoded = img.decodeImage(upright)!;
    expect((decoded.width, decoded.height), (20, 40));
    // Turned clockwise, the left half is now at the top.
    expect(decoded.getPixel(10, 5).r, greaterThan(200));
    expect(decoded.getPixel(10, 35).b, greaterThan(200));
    expect(img.decodeJpgExif(upright)?.imageIfd.orientation ?? 1, 1);
  });

  test('leaves upright and unreadable photos untouched', () {
    final plain = photo();
    expect(uprightPhoto(plain), same(plain));
    final tagged = photo(orientation: 1);
    expect(uprightPhoto(tagged), same(tagged));
    final png = img.encodePng(img.Image(width: 2, height: 2));
    expect(uprightPhoto(png), same(png));
    final junk = Uint8List.fromList([1, 2, 3]);
    expect(uprightPhoto(junk), same(junk));
  });
}
