import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ultralytics_yolo/yolo.dart';
import 'package:ultralytics_yolo/utils/map_converter.dart';
import 'package:ultralytics_yolo/utils/error_handler.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/models.dart';
import 'package:autodentifyr/models/photo_damage.dart';
import 'package:autodentifyr/presentation/widgets/photo_results_view.dart';
import 'package:autodentifyr/services/model_manager.dart';
import 'package:autodentifyr/services/upright_photo.dart';

typedef PhotoPicker = Future<Uint8List?> Function();
typedef PhotoPredictor = Future<Map<String, dynamic>> Function(Uint8List photo);

enum _Stage { start, analyzing, pickFailed, analysisFailed, results }

/// A screen for analyzing damage from uploaded images
class SingleImageScreen extends StatefulWidget {
  const SingleImageScreen({
    super.key,
    this.modelManager,
    this.pickPhoto,
    this.predict,
  });

  final ModelManager? modelManager;

  /// Replaces the device's photo library, for tests.
  final PhotoPicker? pickPhoto;

  /// Replaces the on-device model, for tests.
  final PhotoPredictor? predict;

  @override
  State<SingleImageScreen> createState() => _SingleImageScreenState();
}

class _SingleImageScreenState extends State<SingleImageScreen> {
  final _reportKey = GlobalKey();
  late final PhotoPicker _pickPhoto = widget.pickPhoto ?? _pickFromGallery;
  PhotoPredictor? _predict;
  String? _modelError;
  _Stage _stage = _Stage.start;
  MemoryImage? _photo;
  Size _photoSize = Size.zero;
  List<PhotoDamage> _damages = const [];
  bool _isSharing = false;

  @override
  void initState() {
    super.initState();
    _predict = widget.predict;
    if (_predict == null) _loadModel();
  }

  Future<void> _loadModel() async {
    String? modelPath;
    try {
      modelPath = await (widget.modelManager ?? ModelManager()).getModelPath(
        ModelType.detect,
      );
      if (!mounted) return;
      if (modelPath == null) {
        setState(
          () => _modelError =
              'Damage model is unavailable. Photo analysis cannot start.',
        );
        return;
      }
      final yolo = YOLO(modelPath: modelPath, task: ModelType.detect.task);
      if (!await yolo.loadModel()) {
        throw StateError('Damage model failed to load.');
      }
      if (!mounted) return;
      setState(
        () =>
            _predict = (photo) =>
                yolo.predict(photo, iouThreshold: photoIouThreshold),
      );
    } catch (e) {
      if (!mounted) return;
      final error = YOLOErrorHandler.handleError(
        e,
        'Failed to load model $modelPath for task ${ModelType.detect.task.name}',
      );
      setState(() => _modelError = 'Error loading model: ${error.message}');
    }
  }

  static Future<Uint8List?> _pickFromGallery() async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    return file?.readAsBytes();
  }

  /// Picks an image from the gallery and runs inference
  Future<void> _pickAndAnalyze() async {
    final Uint8List? picked;
    try {
      picked = await _pickPhoto();
    } catch (error) {
      debugPrint('Unable to open the photo library: $error');
      if (mounted) setState(() => _stage = _Stage.pickFailed);
      return;
    }
    if (picked == null || !mounted) return;

    setState(() => _stage = _Stage.analyzing);
    try {
      final photo = await uprightPhotoInBackground(picked);
      final size = await _sizeOf(photo);
      final result = await _predict!(photo);
      final boxes = result['boxes'];
      final damages = boxes is List
          ? MapConverter.convertBoxesList(
              boxes,
            ).map(PhotoDamage.fromDetection).toList()
          : const <PhotoDamage>[];
      if (!mounted) return;
      setState(() {
        _photo = MemoryImage(photo);
        _photoSize = size;
        _damages = damages;
        _stage = _Stage.results;
      });
    } catch (error, stackTrace) {
      debugPrint('Error processing image: $error\n$stackTrace');
      if (mounted) setState(() => _stage = _Stage.analysisFailed);
    }
  }

  static Future<Size> _sizeOf(Uint8List photo) async {
    final image = await decodeImageFromList(photo);
    final size = Size(image.width.toDouble(), image.height.toDouble());
    image.dispose();
    return size;
  }

  /// Shares the photo, the whole list and the total as one image
  Future<void> _share(Rect origin) async {
    setState(() => _isSharing = true);
    try {
      final report =
          _reportKey.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      final image = await report.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/autodentifyr_upload_report.png');
      await file.writeAsBytes(data!.buffer.asUint8List());
      await SharePlus.instance.share(
        ShareParams(files: [XFile(file.path)], sharePositionOrigin: origin),
      );
    } catch (error) {
      debugPrint('Error sharing report: $error');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('The result could not be shared. Please try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Photo Analysis')),
    body: _stage == _Stage.results
        ? PhotoResultsView(
            photo: _photo!,
            photoSize: _photoSize,
            damages: _damages,
            reportKey: _reportKey,
            isSharing: _isSharing,
            onAnotherPhoto: _pickAndAnalyze,
            onShare: _share,
          )
        : _message(),
  );

  Widget _message() {
    if (_modelError case final error?) {
      return _StatusMessage(
        icon: Icons.error_outline,
        title: 'Photo analysis is unavailable',
        detail: error,
      );
    }
    if (_predict == null) {
      return const _StatusMessage(title: 'Getting ready', isBusy: true);
    }
    return switch (_stage) {
      _Stage.analyzing => const _StatusMessage(
        title: 'Checking for damage',
        isBusy: true,
      ),
      _Stage.pickFailed => _StatusMessage(
        icon: Icons.error_outline,
        title: 'Your photos could not be opened',
        detail: 'Check that the app is allowed to use your photos.',
        action: 'Try again',
        onAction: _pickAndAnalyze,
      ),
      _Stage.analysisFailed => _StatusMessage(
        icon: Icons.error_outline,
        title: 'That photo could not be checked',
        detail: 'The file may be damaged or in a format the app cannot read.',
        action: 'Try another photo',
        onAction: _pickAndAnalyze,
      ),
      _ => _StatusMessage(
        icon: Icons.image_outlined,
        title: 'Check a photo for damage',
        detail:
            'Choose a clear, close photo of one area. '
            'The result is not saved.',
        action: 'Choose photo',
        onAction: _pickAndAnalyze,
      ),
    };
  }
}

/// A centered explanation with at most one thing to do next.
class _StatusMessage extends StatelessWidget {
  const _StatusMessage({
    required this.title,
    this.icon,
    this.detail,
    this.action,
    this.onAction,
    this.isBusy = false,
  });

  final String title;
  final IconData? icon;
  final String? detail;
  final String? action;
  final VoidCallback? onAction;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Semantics(
                        liveRegion: true,
                        child: Column(
                          children: [
                            if (isBusy)
                              const CircularProgressIndicator()
                            else if (icon != null)
                              Icon(
                                icon,
                                size: 48,
                                color: theme.colorScheme.primary,
                              ),
                            const SizedBox(height: 20),
                            Text(
                              title,
                              textAlign: TextAlign.center,
                              style: theme.textTheme.headlineSmall,
                            ),
                            if (detail != null) ...[
                              const SizedBox(height: 8),
                              Text(
                                detail!,
                                textAlign: TextAlign.center,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: AppThemeColors.of(context).mutedInk,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                if (action != null)
                  FilledButton(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(64, 54),
                    ),
                    onPressed: onAction,
                    child: Text(action!),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
