import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show FlutterError, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ultralytics_yolo/utils/map_converter.dart';
import 'package:ultralytics_yolo/config/channel_config.dart';
import 'package:autodentifyr/models/models.dart';
import 'model_path_cache.dart';

/// Resolves bundled and locally cached YOLO models.
class ModelManager {
  static final _modelPaths = ModelPathCache();

  static final MethodChannel _channel =
      ChannelConfig.createSingleImageChannel();
  static const MethodChannel _androidAssetsChannel = MethodChannel(
    'autodentifyr/model_assets',
  );

  /// Callback for download progress updates (0.0 to 1.0)
  final void Function(double progress)? onDownloadProgress;

  /// Callback for status message updates
  final void Function(String message)? onStatusUpdate;

  ModelManager({this.onDownloadProgress, this.onStatusUpdate});

  /// Gets the appropriate model path for the current platform and model type.
  Future<String?> getModelPath(ModelType modelType) async {
    final platform = Platform.isIOS
        ? 'ios'
        : Platform.isAndroid
        ? 'android'
        : null;
    if (platform == null) return null;

    _updateStatus('Checking for ${modelType.modelName} model...');
    return _modelPaths.resolve(
      key: (
        platform: platform,
        modelName: modelType.modelName,
        task: modelType.task.name,
      ),
      onStatus: onStatusUpdate,
      onProgress: onDownloadProgress,
      load: (status, progress) {
        // The resolver broadcasts updates to every manager sharing this load.
        final resolver = ModelManager(
          onStatusUpdate: status,
          onDownloadProgress: progress,
        );
        return platform == 'ios'
            ? resolver._getIOSModelPath(modelType)
            : resolver._getAndroidModelPath(modelType);
      },
    );
  }

  /// Gets the iOS model path (.mlpackage format).
  Future<String?> _getIOSModelPath(ModelType modelType) async {
    try {
      final bundleCheck = await _checkModelExistsInBundle(modelType.modelName);
      if (bundleCheck['exists'] == true) return modelType.modelName;
    } catch (_) {}
    final dir = await getApplicationDocumentsDirectory();
    final modelDir = Directory('${dir.path}/${modelType.modelName}.mlpackage');
    if (await modelDir.exists()) {
      if (await File('${modelDir.path}/Manifest.json').exists()) {
        return modelDir.path;
      }
      await modelDir.delete(recursive: true);
    }
    try {
      final zipData = await rootBundle.load(
        'assets/models/${modelType.modelName}.mlpackage.zip',
      );
      return await extractModelZip(Uint8List.sublistView(zipData), modelDir);
    } on FlutterError {
      return null;
    }
  }

  /// Check if a model exists in the iOS bundle
  Future<Map<String, dynamic>> _checkModelExistsInBundle(
    String modelName,
  ) async {
    if (!Platform.isIOS) return {'exists': false};
    try {
      final result = await _channel.invokeMethod('checkModelExists', {
        'modelPath': modelName,
      });
      return MapConverter.convertToTypedMap(result);
    } catch (_) {
      return {'exists': false};
    }
  }

  /// Gets the Android model path (.tflite format)
  Future<String?> _getAndroidModelPath(ModelType modelType) async {
    final bundledName = '${modelType.modelName}.tflite';

    // LiteRT 2.x requires a filesystem path even when metadata can be read
    // directly from Android assets. Materialize the installed bundle first.
    final bundledPath = await _androidAssetsChannel.invokeMethod<String>(
      'materializeModel',
      {'name': bundledName},
    );
    if (bundledPath != null) return bundledPath;

    // Check local storage
    final dir = await getApplicationDocumentsDirectory();
    final modelFile = File('${dir.path}/$bundledName');
    return await modelFile.exists() ? modelFile.path : null;
  }

  @visibleForTesting
  Future<String?> extractModelZip(List<int> bytes, Directory targetDir) async {
    try {
      _updateStatus('Extracting model...');
      final archive = ZipDecoder().decodeBytes(
        bytes,
        verify: true,
        throwOnError: true,
      );
      await targetDir.create(recursive: true);
      String? prefix;
      if (archive.files.isNotEmpty) {
        final first = archive.files.first.name;
        if (first.contains('/') &&
            first.split('/').first.endsWith('.mlpackage')) {
          final topDir = first.split('/').first;
          if (archive.files.every(
            (f) => f.name.startsWith('$topDir/') || f.name == topDir,
          )) {
            prefix = '$topDir/';
          }
        }
      }
      var hasContent = false;
      for (final file in archive) {
        var filename = file.name;
        if (prefix != null) {
          if (filename.startsWith(prefix)) {
            filename = filename.substring(prefix.length);
          } else if (filename == prefix.replaceAll('/', '')) {
            continue;
          }
        }
        if (filename.isEmpty) continue;
        if (file.isFile) {
          if (file.isSymbolicLink || filename.split('/').contains('..')) {
            throw const FormatException('Invalid model entry');
          }
          // Reading the content triggers lazy decompression and CRC checks.
          final content = file.content;
          final outputFile = File('${targetDir.path}/$filename');
          await outputFile.parent.create(recursive: true);
          await outputFile.writeAsBytes(content);
          if (content.isNotEmpty) hasContent = true;
        }
      }
      if (!hasContent) throw const FormatException('Empty model archive');
      return targetDir.path;
    } catch (_) {
      if (await targetDir.exists()) {
        await targetDir.delete(recursive: true);
      }
      return null;
    }
  }

  /// Updates the status message
  void _updateStatus(String message) => onStatusUpdate?.call(message);
}
