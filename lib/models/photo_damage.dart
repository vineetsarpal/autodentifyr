import 'dart:ui';

import 'package:autodentifyr/models/damage_prices.dart';

/// One likely damage found in an uploaded photo.
class PhotoDamage {
  const PhotoDamage({
    required this.name,
    this.confidence,
    this.estimate,
    this.box,
  });

  factory PhotoDamage.fromDetection(Map<String, dynamic> detection) {
    final rawName = (detection['className'] as String?)?.toLowerCase() ?? '';
    final name = rawName
        .replaceAll('doorouter', 'door outer')
        .replaceAll('quaterpanel', 'quarter panel')
        .replaceAll('-', ' ')
        .trim();
    return PhotoDamage(
      name: name.isEmpty
          ? 'Unknown'
          : name[0].toUpperCase() + name.substring(1),
      confidence: (detection['confidence'] as num?)?.toDouble().clamp(0, 1),
      estimate: damagePriceOf(rawName),
      box: _boxOf(detection),
    );
  }

  final String name;
  final double? confidence;

  /// Null when this type of damage has no fixed price.
  final double? estimate;

  /// Position as fractions of the photo's width and height, when known.
  final Rect? box;

  static Rect? _boxOf(Map<String, dynamic> detection) {
    final source = detection['normalizedBox'] is Map
        ? detection['normalizedBox'] as Map
        : detection;
    final sides = [
      source['left'] ?? source['x1_norm'],
      source['top'] ?? source['y1_norm'],
      source['right'] ?? source['x2_norm'],
      source['bottom'] ?? source['y2_norm'],
    ];
    if (sides.any((side) => side is! num)) return null;
    final [left, top, right, bottom] = [
      for (final side in sides) (side as num).toDouble().clamp(0.0, 1.0),
    ];
    return Rect.fromLTRB(left, top, right, bottom);
  }
}
