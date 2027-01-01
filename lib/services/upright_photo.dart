import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Turns a photo upright when it relies on a rotation tag.
///
/// Phone cameras often store a sideways photo plus a tag. Flutter follows the
/// tag but Android's detector does not, so without this the detector would see
/// a sideways vehicle and report positions that do not match the display.
///
/// Returns the same bytes when there is nothing to turn.
Uint8List uprightPhoto(Uint8List bytes) {
  try {
    final orientation = img.decodeJpgExif(bytes)?.imageIfd.orientation ?? 1;
    if (orientation == 1) return bytes;
    final photo = img.decodeJpg(bytes);
    if (photo == null) return bytes;
    return img.encodeJpg(img.bakeOrientation(photo), quality: 95);
  } on Exception {
    return bytes;
  } on Error {
    // The decoder throws range errors on malformed data.
    return bytes;
  }
}
