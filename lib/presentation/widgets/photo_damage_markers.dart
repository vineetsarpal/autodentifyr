import 'dart:math' as math;

import 'package:autodentifyr/models/photo_damage.dart';
import 'package:autodentifyr/presentation/widgets/numbered_marker.dart';
import 'package:flutter/material.dart';

/// Marker centers as close as possible to [targets], inside [area] and not
/// overlapping where there is room.
List<Offset> placeMarkers(
  List<Offset> targets,
  Size area,
  double diameter, {
  double gap = 8,
}) {
  final radius = diameter / 2;
  double inside(double value, double extent) => extent <= diameter
      ? extent / 2
      : value.clamp(radius, extent - radius).toDouble();
  Offset clamp(Offset point) =>
      Offset(inside(point.dx, area.width), inside(point.dy, area.height));

  final placed = <Offset>[];
  bool isFree(Offset point) =>
      placed.every((other) => (other - point).distance >= diameter + gap - .01);

  for (final target in targets) {
    final start = clamp(target);
    var center = start;
    final step = (diameter + gap) / 4;
    search:
    for (
      var distance = 0.0;
      distance <= area.longestSide && !isFree(center);
      distance += step
    ) {
      for (var turn = 0; turn < 24; turn++) {
        final candidate = clamp(
          start + Offset.fromDirection(turn * math.pi / 12, distance),
        );
        if (isFree(candidate)) {
          center = candidate;
          break search;
        }
      }
    }
    placed.add(center);
  }
  return placed;
}

/// A whole photo with a numbered marker on each damage that has a position.
///
/// Numbers follow the order of [damages], so they match a list beside it.
class PhotoWithMarkers extends StatelessWidget {
  const PhotoWithMarkers({
    super.key,
    required this.photo,
    required this.photoSize,
    required this.damages,
  });

  final ImageProvider photo;
  final Size photoSize;
  final List<PhotoDamage> damages;

  @override
  Widget build(BuildContext context) {
    final diameter = MediaQuery.textScalerOf(context).scale(32);
    final marked = [
      for (final (index, damage) in damages.indexed)
        if (damage.box case final box?) (number: index + 1, box: box),
    ];
    return Semantics(
      image: true,
      label: marked.isEmpty
          ? 'Analyzed photo'
          : 'Analyzed photo with ${marked.length} numbered '
                '${marked.length == 1 ? 'marker' : 'markers'}',
      excludeSemantics: true,
      child: AspectRatio(
        aspectRatio: photoSize.aspectRatio,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final area = constraints.biggest;
            final centers = placeMarkers(
              [
                for (final mark in marked)
                  Offset(
                    mark.box.center.dx * area.width,
                    mark.box.center.dy * area.height,
                  ),
              ],
              area,
              diameter,
            );
            return Stack(
              children: [
                Positioned.fill(
                  child: Image(image: photo, fit: BoxFit.fill),
                ),
                for (final (index, mark) in marked.indexed)
                  Positioned(
                    left: centers[index].dx - diameter / 2,
                    top: centers[index].dy - diameter / 2,
                    child: NumberedMarker(number: mark.number),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
