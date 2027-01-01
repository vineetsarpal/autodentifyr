import 'dart:ui';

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
      estimate: _prices[rawName],
      box: _boxOf(detection),
    );
  }

  static const _prices = <String, double>{
    'front-windscreen-damage': 650,
    'headlight-damage': 350,
    'rear-windscreen-damage': 550,
    'runningboard-damage': 400,
    'sidemirror-damage': 250,
    'taillight-damage': 300,
    'bonnet-dent': 450,
    'boot-dent': 450,
    'doorouter-dent': 500,
    'fender-dent': 350,
    'front-bumper-dent': 400,
    'quaterpanel-dent': 550,
    'rear-bumper-dent': 400,
    'roof-dent': 750,
  };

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
