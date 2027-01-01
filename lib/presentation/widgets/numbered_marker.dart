import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A numbered damage marker that matches a photo or diagram to its list entry.
class NumberedMarker extends StatelessWidget {
  const NumberedMarker({super.key, required this.number, this.size = 32});

  final int number;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = AppThemeColors.of(context);
    final diameter = MediaQuery.textScalerOf(context).scale(size);
    return Container(
      width: diameter,
      height: diameter,
      padding: EdgeInsets.all(diameter * .1),
      decoration: BoxDecoration(
        color: colors.damage,
        shape: BoxShape.circle,
        border: Border.all(color: colors.onDamage, width: 2),
      ),
      child: FittedBox(
        child: Text(
          '$number',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: colors.onDamage,
            fontWeight: FontWeight.w700,
            height: 1.1,
          ),
        ),
      ),
    );
  }
}
