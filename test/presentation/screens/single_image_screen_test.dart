import 'package:autodentifyr/models/models.dart';
import 'package:autodentifyr/presentation/screens/single_image_screen.dart';
import 'package:autodentifyr/services/model_manager.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
    'a missing model replaces photo loading with a persistent error',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(home: SingleImageScreen(modelManager: _MissingModel())),
      );
      await tester.pumpAndSettle();
      expect(
        find.textContaining('Damage model is unavailable'),
        findsOneWidget,
      );
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Select Image'), findsNothing);
    },
  );
}

class _MissingModel extends ModelManager {
  @override
  Future<String?> getModelPath(ModelType modelType) async => null;
}
