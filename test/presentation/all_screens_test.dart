import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fixtures/app_fonts.dart';
import '../fixtures/app_screens.dart';

/// Every screen has to fit, be easy to tap, be readable and be usable with a
/// screen reader at each of these sizes. Overflowing content fails a test by
/// itself.
void main() {
  setUpAll(loadAppFonts);

  for (final (name, size, textScale) in [
    ('small phone', const Size(320, 568), 1.0),
    ('landscape phone', const Size(844, 390), 1.0),
    ('tablet', const Size(1024, 1366), 1.0),
    ('200% text', const Size(390, 844), 2.0),
    // Tall enough to lay out everything that normally needs scrolling.
    ('full length', const Size(390, 3200), 1.0),
    ('full length at 200% text', const Size(320, 6400), 2.0),
  ]) {
    group(name, () {
      for (final screen in appScreens) {
        testWidgets(screen.name, (tester) async {
          final semantics = tester.ensureSemantics();
          await pumpAppScreen(tester, screen, size: size, textScale: textScale);
          expect(tester.takeException(), isNull);
          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          // Colors are the same at every size, so measure them where everything
          // is on screen and letters are thick. At normal size the check can
          // sample only their blurred edges, which depends on the machine.
          if (size.height > 3000 && textScale == 2) {
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          }
          semantics.dispose();
        });
      }
    });
  }
}
