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
