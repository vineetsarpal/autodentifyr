import 'package:flutter/material.dart';
import 'package:autodentifyr/core/theme/app_palette.dart';
import 'package:ultralytics_yolo/yolo_streaming_config.dart';
import 'package:ultralytics_yolo/yolo_view.dart';
import 'package:autodentifyr/presentation/controllers/camera_inference_controller.dart';
import 'model_loading_overlay.dart';

/// Main content widget that handles the camera view and loading states
class CameraInferenceContent extends StatelessWidget {
  const CameraInferenceContent({
    super.key,
    required this.controller,
    this.rebuildKey = 0,
  });

  final CameraInferenceController controller;
  final int rebuildKey;

  @override
  Widget build(BuildContext context) {
    if (controller.modelPath != null && !controller.isModelLoading) {
      return _LiveCamera(
        key: ValueKey(
          'yolo_view_${controller.modelPath}_${controller.selectedModel.task.name}_$rebuildKey',
        ),
        controller: controller,
      );
    } else if (controller.isModelLoading) {
      return ModelLoadingOverlay(
        loadingMessage: controller.loadingMessage,
        downloadProgress: controller.downloadProgress,
      );
    } else {
      return const Center(
        child: Text(
          'No model loaded',
          style: TextStyle(color: AppPalette.whiteColor),
        ),
      );
    }
  }
}

enum _LoadState { loading, ready, failed }

// Native readiness belongs to this platform view. A keyed restart must wait
// for its own setModel even when the model path is already cached.
class _LiveCamera extends StatefulWidget {
  const _LiveCamera({super.key, required this.controller});

  final CameraInferenceController controller;

  @override
  State<_LiveCamera> createState() => _LiveCameraState();
}

class _LiveCameraState extends State<_LiveCamera> {
  _LoadState _state = _LoadState.loading;

  void _setLoadState(_LoadState state) {
    if (mounted) setState(() => _state = state);
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    if (_state == _LoadState.failed) {
      return const Center(
        child: Text(
          'Unable to load the model. Please try again.',
          style: TextStyle(color: AppPalette.whiteColor),
        ),
      );
    }
    return Stack(
      fit: StackFit.expand,
      children: [
        YOLOView(
          onModelLoad: (_, _) => _setLoadState(_LoadState.ready),
          onModelError: (_, _, _) => _setLoadState(_LoadState.failed),
          confidenceThreshold: controller.confidenceThreshold,
          iouThreshold: controller.yoloController.iouThreshold,
          controller: controller.yoloController,
          modelPath: controller.modelPath!,
          task: controller.selectedModel.task,
          streamingConfig: const YOLOStreamingConfig.minimal(),
          onResult: controller.onDetectionResults,
          onPerformanceMetrics: (metrics) =>
              controller.onPerformanceMetrics(metrics.fps),
          onZoomChanged: controller.onZoomChanged,
          lensFacing: LensFacing.back,
        ),

        if (_state == _LoadState.loading)
          ModelLoadingOverlay(
            loadingMessage:
                'Loading ${controller.selectedModel.modelName} model...',
            downloadProgress: 0,
          ),
      ],
    );
  }
}
