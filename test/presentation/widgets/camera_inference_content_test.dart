import 'dart:async';

import 'package:autodentifyr/presentation/controllers/camera_inference_controller.dart';
import 'package:autodentifyr/presentation/widgets/camera_inference_content.dart';
import 'package:autodentifyr/presentation/widgets/model_loading_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ultralytics_yolo/yolo_view.dart';

class _BundledCamera extends CameraInferenceController {
  @override
  String get modelPath => 'best';
}

void main() {
  testWidgets('each camera waits for native load and ignores stale callbacks', (
    tester,
  ) async {
    final controller = _BundledCamera();
    addTearDown(controller.dispose);
    const channel = MethodChannel('yolo_single_image_channel');
    final messenger = tester.binding.defaultBinaryMessenger;
    // Hold inspection open so the plugin doesn't create a real camera.
    final inspection = Completer<Object?>();
    messenger.setMockMethodCallHandler(channel, (_) => inspection.future);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    Future<YOLOView> showCamera(int key) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CameraInferenceContent(
              controller: controller,
              rebuildKey: key,
            ),
          ),
        ),
      );
      expect(find.byType(ModelLoadingOverlay), findsOneWidget);
      return tester.widget<YOLOView>(find.byType(YOLOView));
    }

    final first = await showCamera(0);
    expect(first.confidenceThreshold, 0.5);
    expect(first.iouThreshold, 0.5);
    first.onModelLoad!(first.modelPath, first.task);
    await tester.pump();
    expect(find.byType(ModelLoadingOverlay), findsNothing);
    expect(find.byType(YOLOView), findsOneWidget);

    final second = await showCamera(1);
    first.onModelLoad!(first.modelPath, first.task);
    await tester.pump();
    expect(find.byType(ModelLoadingOverlay), findsOneWidget);
    second.onModelError!(
      StateError('native failure'),
      second.modelPath,
      second.task,
    );
    await tester.pump();
    expect(find.byType(ModelLoadingOverlay), findsNothing);
    expect(find.byType(YOLOView), findsNothing);
    expect(find.textContaining('Unable to load'), findsOneWidget);

    final pending = await showCamera(2);
    await tester.pumpWidget(const SizedBox());
    pending.onModelLoad!(pending.modelPath, pending.task);
    pending.onModelError!(StateError('late'), pending.modelPath, pending.task);
    inspection.complete({'task': 'detect'});
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
