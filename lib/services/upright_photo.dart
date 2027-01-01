import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;

/// Turns a photo upright when it relies on a rotation tag.
///
/// Phone cameras often store a sideways photo plus a tag. Flutter follows the
/// tag but Android's detector does not, so without this the detector would see
/// a sideways vehicle and report positions that do not match the display.
///
/// Returns the same bytes when there is nothing to turn.
Uint8List uprightPhoto(Uint8List bytes) {
  if (!_needsTurning(bytes)) return bytes;
  try {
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

/// [uprightPhoto] without blocking the screen while a photo is turned.
Future<Uint8List> uprightPhotoInBackground(Uint8List bytes) async =>
    _needsTurning(bytes) ? compute(uprightPhoto, bytes) : bytes;

bool _needsTurning(Uint8List bytes) {
  try {
    return (img.decodeJpgExif(bytes)?.imageIfd.orientation ?? 1) != 1;
  } on Exception {
    return false;
  } on Error {
    return false;
  }
}
