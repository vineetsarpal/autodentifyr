import 'dart:io';
import 'dart:ui' as ui;

import 'package:autodentifyr/models/assessment.dart';
import 'package:autodentifyr/presentation/widgets/observation_evidence.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  late Directory directory;
  setUpAll(() => directory = Directory.systemTemp.createTempSync('outline'));
  tearDownAll(() => directory.deleteSync(recursive: true));

  /// Draws a black photo of [width] in a 300 px box and counts the white
  /// pixels across the detection's left edge.
  Future<int> outlineWidth(WidgetTester tester, int width) async {
    final file = File('${directory.path}/$width.png')
      ..writeAsBytesSync(
        img.encodePng(img.Image(width: width, height: width ~/ 2)),
      );
    final key = GlobalKey();
    await tester.runAsync(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: RepaintBoundary(
              key: key,
              child: SizedBox(
                width: 300,
                height: 150,
                child: ObservationImageOverlay(
                  capture: Capture(
                    id: 'capture-1',
                    source: CaptureSource.camera,
                    localPath: file.path,
                    acceptedByProfileId: 'appraiser-1',
                    acceptedAt: DateTime.utc(2026),
                  ),
                  observation: const DamageObservation(
                    id: 'observation-1',
                    captureId: 'capture-1',
                    rawClass: 'dent',
                    confidence: .8,
                    bounds: ObservationBounds(
                      left: .2,
                      top: .2,
                      width: .6,
                      height: .6,
                    ),
                    modelIdentifier: 'test-model',
                  ),
                  imageKey: const Key('image'),
                  boundsKey: const Key('bounds'),
                  outlineColor: Colors.white,
                ),
              ),
            ),
          ),
        ),
      );
      await precacheImage(FileImage(file), key.currentContext!);
    });
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    return (await tester.runAsync(() async {
      final image = await boundary.toImage();
      final data = (await image.toByteData(
        format: ui.ImageByteFormat.rawRgba,
      ))!;
      var white = 0;
      for (var x = 40; x < 80; x++) {
        if (data.getUint8((75 * 300 + x) * 4) > 200) white++;
      }
      return white;
    }))!;
  }

  testWidgets('the outline is as thick on a large photo as on a small one', (
    tester,
  ) async {
    expect(await outlineWidth(tester, 200), inInclusiveRange(2, 4));
    expect(await outlineWidth(tester, 3000), inInclusiveRange(2, 4));
  });
}
