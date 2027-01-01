import 'dart:async';
import 'dart:typed_data';

import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/models.dart';
import 'package:autodentifyr/presentation/screens/single_image_screen.dart';
import 'package:autodentifyr/services/model_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  final photo = Uint8List.fromList(
    img.encodePng(img.Image(width: 20, height: 12)),
  );

  Future<void> pump(WidgetTester tester, SingleImageScreen screen) =>
      tester.pumpWidget(MaterialApp(theme: AppTheme.light, home: screen));

  /// Lets real image decoding and isolates finish.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 20; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 25)),
      );
      await tester.pump();
    }
  }

  testWidgets(
    'a missing model replaces photo loading with a persistent error',
    (tester) async {
      await pump(tester, SingleImageScreen(modelManager: _MissingModel()));
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Damage model is unavailable'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Choose photo'), findsNothing);
    },
  );

  testWidgets('shows progress, then results for the chosen photo', (
    tester,
  ) async {
    final analysis = Completer<Map<String, dynamic>>();
    await pump(
      tester,
      SingleImageScreen(
        pickPhoto: () async => photo,
        predict: (_) => analysis.future,
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await settle(tester);
    expect(find.text('Checking for damage'), findsOneWidget);
    expect(find.text('Choose photo'), findsNothing);

    analysis.complete({
      'boxes': [
        {'className': 'front-bumper-dent', 'confidence': .7},
      ],
    });
    await settle(tester);
    expect(find.text('1 likely damage'), findsOneWidget);
    expect(find.text('Front bumper dent'), findsOneWidget);
  });

  testWidgets('canceling the picker changes nothing', (tester) async {
    await pump(
      tester,
      SingleImageScreen(
        pickPhoto: () async => null,
        predict: (_) async => fail('nothing was chosen'),
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await settle(tester);
    expect(find.text('Choose photo'), findsOneWidget);
  });

  testWidgets('a failed analysis explains itself and can be retried', (
    tester,
  ) async {
    var attempts = 0;
    await pump(
      tester,
      SingleImageScreen(
        pickPhoto: () async => photo,
        predict: (_) async {
          if (attempts++ == 0) throw StateError('boom');
          return {'boxes': <Object>[]};
        },
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await settle(tester);
    expect(find.text('That photo could not be checked'), findsOneWidget);
    expect(find.textContaining('boom'), findsNothing);

    await tester.tap(find.text('Try another photo'));
    await settle(tester);
    expect(find.text('No damage detected'), findsOneWidget);
  });

  testWidgets('a photo library that cannot open says so', (tester) async {
    await pump(
      tester,
      SingleImageScreen(
        pickPhoto: () async => throw StateError('denied'),
        predict: (_) async => const {},
      ),
    );
    await tester.tap(find.text('Choose photo'));
    await settle(tester);
    expect(find.text('Your photos could not be opened'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
  });
}

class _MissingModel extends ModelManager {
  @override
  Future<String?> getModelPath(ModelType modelType) async => null;
}
