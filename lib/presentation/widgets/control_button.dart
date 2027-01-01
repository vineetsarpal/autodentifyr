import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

/// A round button that stays readable on top of the live camera.
class ControlButton extends StatelessWidget {
  const ControlButton({
    super.key,
    required this.tooltip,
    required this.onPressed,
    required this.child,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final Widget child;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    style: IconButton.styleFrom(
      backgroundColor: AppColors.photoScrim,
      foregroundColor: AppColors.surface,
      fixedSize: const Size.square(48),
    ),
    icon: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}
