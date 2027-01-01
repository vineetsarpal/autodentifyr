import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/vehicle_component.dart';
import 'package:autodentifyr/presentation/widgets/numbered_marker.dart';
import 'package:autodentifyr/presentation/widgets/vehicle_findings_map_geometry.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

final _geometry = VehicleMapGeometry.forView(VehicleView.top);

/// The drawn vehicle, without the empty margin in the geometry's own size.
final _bounds =
    [for (final part in _geometry.parts) part.path, ..._geometry.details]
        .map((path) => path.getBounds())
        .reduce((a, b) => a.expandToInclude(b))
        .inflate(3);

/// A read-only vehicle seen from above, front at the top, showing where
/// damage is.
///
/// Screen readers skip it unless [semanticLabel] is given.
class VehicleDamageDiagram extends StatelessWidget {
  const VehicleDamageDiagram({
    super.key,
    this.damaged = const {},
    this.numbered,
    this.number,
    this.lineColor,
    this.fillColor,
    this.semanticLabel,
  });

  /// Width divided by height.
  static final double aspectRatio = _bounds.width / _bounds.height;

  final Set<VehicleComponentId> damaged;

  /// The component that carries [number].
  final VehicleComponentId? numbered;
  final int? number;
  final Color? lineColor;
  final Color? fillColor;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final diagram = AspectRatio(
      aspectRatio: aspectRatio,
      child: LayoutBuilder(
        builder: (context, constraints) => Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _DamagePainter(
                  damaged: damaged,
                  line: lineColor ?? scheme.onSurface,
                  fill: fillColor ?? scheme.surface,
                  damage: AppThemeColors.of(context).damage,
                ),
              ),
            ),
            if (numbered != null && number != null)
              _marker(constraints.biggest.width / _bounds.width),
          ],
        ),
      ),
    );
    return semanticLabel == null
        ? ExcludeSemantics(child: diagram)
        : Semantics(
            label: semanticLabel,
            image: true,
            excludeSemantics: true,
            child: diagram,
          );
  }

  Widget _marker(double scale) {
    final part = _geometry.parts.firstWhere(
      (part) => part.componentId == numbered,
    );
    final center = (part.path.getBounds().center - _bounds.topLeft) * scale;
    return Positioned(
      left: center.dx,
      top: center.dy,
      child: FractionalTranslation(
        translation: const Offset(-.5, -.5),
        child: NumberedMarker(number: number!, size: 22),
      ),
    );
  }
}

class _DamagePainter extends CustomPainter {
  const _DamagePainter({
    required this.damaged,
    required this.line,
    required this.fill,
    required this.damage,
  });

  final Set<VehicleComponentId> damaged;
  final Color line;
  final Color fill;
  final Color damage;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _bounds.width;
    canvas
      ..save()
      ..scale(scale)
      ..translate(-_bounds.left, -_bounds.top);
    final stroke = Paint()
      ..color = line
      ..style = PaintingStyle.stroke
      // Constant on screen, so small thumbnails stay legible.
      ..strokeWidth = (size.width < 60 ? .9 : 1.4) / scale
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    for (final part in _geometry.parts) {
      canvas
        ..drawPath(
          part.path,
          Paint()..color = damaged.contains(part.componentId) ? damage : fill,
        )
        ..drawPath(part.path, stroke);
    }
    for (final detail in _geometry.details) {
      canvas.drawPath(detail, stroke);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_DamagePainter old) =>
      !setEquals(old.damaged, damaged) ||
      old.line != line ||
      old.fill != fill ||
      old.damage != damage;
}
