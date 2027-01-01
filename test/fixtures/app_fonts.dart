import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';

/// Loads the bundled fonts for tests that depend on real text sizes. Without
/// this, flutter_test draws every letter as a wide square.
Future<void> loadAppFonts() async {
  const families = {
    'Barlow': ['Barlow-Regular', 'Barlow-Medium', 'Barlow-SemiBold'],
    'Barlow Semi Condensed': ['BarlowSemiCondensed-Bold'],
  };
  for (final MapEntry(key: family, value: files) in families.entries) {
    final loader = FontLoader(family);
    for (final file in files) {
      loader.addFont(rootBundle.load('assets/fonts/$file.ttf'));
    }
    await loader.load();
  }
}

/// Whether [word] in the text found by [finder] is broken across lines.
bool isWordSplit(WidgetTester tester, Finder finder, String word) {
  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: finder, matching: find.byType(RichText)),
  );
  final start = paragraph.text.toPlainText().indexOf(word);
  expect(start, isNonNegative, reason: 'the text contains "$word"');
  final boxes = paragraph.getBoxesForSelection(
    TextSelection(baseOffset: start, extentOffset: start + word.length),
  );
  return boxes.map((box) => box.top).toSet().length > 1;
}
