import 'package:flutter/material.dart';
import 'package:autodentifyr/models/models.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'control_button.dart';

/// A widget containing camera control buttons
class CameraControls extends StatelessWidget {
  const CameraControls({
    super.key,
    required this.currentZoomLevel,
    required this.activeSlider,
    required this.onZoomChanged,
    required this.onSliderToggled,
    required this.onCapture,
    required this.isLandscape,
    this.isCapturing = false,
  });

  final double currentZoomLevel;
  final SliderType activeSlider;
  final ValueChanged<double> onZoomChanged;
  final ValueChanged<SliderType> onSliderToggled;
  final VoidCallback onCapture;
  final bool isLandscape;
  final bool isCapturing;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      left: false,
      minimum: EdgeInsets.only(right: isLandscape ? 8 : 16),
      child: Stack(
        children: [
          Positioned(
            bottom: isLandscape ? 60 : 80,
            right: 0,
            child: Column(
              children: [
                ControlButton(
                  tooltip: 'Change zoom',
                  onPressed: () => onZoomChanged(
                    currentZoomLevel < 0.75
                        ? 1.0
                        : currentZoomLevel < 2.0
                        ? 3.0
                        : 0.5,
                  ),
                  child: Text(
                    '${currentZoomLevel.toStringAsFixed(1)}x',
                    style: const TextStyle(color: AppColors.surface),
                  ),
                ),
                SizedBox(height: isLandscape ? 8 : 12),
                ControlButton(
                  tooltip: 'Confidence threshold',
                  onPressed: () => onSliderToggled(SliderType.confidence),
                  child: const Icon(Icons.adjust),
                ),
                SizedBox(height: isLandscape ? 12 : 24),
                IconButton(
                  tooltip: 'Capture this view',
                  onPressed: isCapturing ? null : onCapture,
                  iconSize: isLandscape ? 28 : 36,
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.photoScrim,
                    disabledBackgroundColor: AppColors.photoScrim,
                    foregroundColor: AppColors.surface,
                    fixedSize: Size.square(isLandscape ? 52 : 64),
                    side: const BorderSide(color: AppColors.surface, width: 2),
                  ),
                  icon: isCapturing
                      ? const CircularProgressIndicator(
                          color: AppColors.surface,
                        )
                      : const Icon(Icons.camera_alt),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
