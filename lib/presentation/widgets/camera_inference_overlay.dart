import 'package:flutter/material.dart';
import 'package:autodentifyr/models/models.dart';
import 'package:autodentifyr/presentation/controllers/camera_inference_controller.dart';
import 'detection_stats_display.dart';
import 'threshold_pill.dart';

/// Top overlay widget containing model selector, stats, and threshold pills
class CameraInferenceOverlay extends StatelessWidget {
  const CameraInferenceOverlay({
    super.key,
    required this.controller,
    required this.isLandscape,
  });

  final CameraInferenceController controller;
  final bool isLandscape;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: isLandscape ? 8 : 16,
      left: 0,
      right: 0,
      child: SafeArea(
        top: false,
        bottom: false,
        minimum: EdgeInsets.symmetric(horizontal: isLandscape ? 8 : 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ListenableBuilder(
              listenable: controller.statsChanges,
              builder: (context, _) => DetectionStatsDisplay(
                detectionCount: controller.detectionCount,
                currentFps: controller.currentFps,
                totalPriceEstimate: controller.totalPriceEstimate,
                unpricedCount: controller.unpricedCount,
              ),
            ),
            const SizedBox(height: 8),
            ListenableBuilder(
              listenable: controller.controlChanges,
              builder: (context, _) => _buildThresholdPills(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThresholdPills() {
    if (controller.activeSlider == SliderType.confidence) {
      return ThresholdPill(
        label:
            'CONFIDENCE THRESHOLD: ${controller.confidenceThreshold.toStringAsFixed(2)}',
      );
    }
    return const SizedBox.shrink();
  }
}
