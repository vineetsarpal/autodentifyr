import 'package:ultralytics_yolo/models/yolo_task.dart';

export 'vehicle_component.dart';

// Native IoU defaults differ by platform and plugin version.
const photoIouThreshold = 0.7;

enum ModelType {
  detect('best', YOLOTask.detect);

  final String modelName;

  final YOLOTask task;

  const ModelType(this.modelName, this.task);
}

enum SliderType { none, confidence }
