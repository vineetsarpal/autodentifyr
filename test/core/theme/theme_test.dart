import 'dart:math' as math;

import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/core/theme/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrast(Color a, Color b) {
  final lighter = math.max(a.computeLuminance(), b.computeLuminance());
  final darker = math.min(a.computeLuminance(), b.computeLuminance());
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  final theme = AppTheme.light;

  test('uses the approved light palette', () {
    expect(theme.brightness, Brightness.light);
    expect(theme.scaffoldBackgroundColor, const Color(0xFFFFFFFF));
    expect(theme.colorScheme.surface, const Color(0xFFFFFFFF));
    expect(theme.colorScheme.onSurface, const Color(0xFF0D263D));
    expect(theme.colorScheme.onSurfaceVariant, const Color(0xFF50606E));
    expect(theme.colorScheme.primary, const Color(0xFF00607F));
    expect(theme.colorScheme.error, const Color(0xFFC2301A));
    expect(theme.dividerColor, const Color(0xFFD5DCE2));
    final colors = theme.extension<AppThemeColors>()!;
    expect(colors.tint, const Color(0xFFE9F1F4));
    expect(colors.highlight, const Color(0xFF25E4E5));
    expect(colors.damage, const Color(0xFFC2301A));
  });

  test('uses Barlow for text and Barlow Semi Condensed for headings', () {
    expect(theme.textTheme.bodyMedium!.fontFamily, 'Barlow');
    expect(theme.textTheme.titleMedium!.fontFamily, 'Barlow');
    expect(theme.textTheme.titleLarge!.fontFamily, 'Barlow Semi Condensed');
    expect(theme.textTheme.headlineSmall!.fontFamily, 'Barlow Semi Condensed');
  });

  test('bundles every declared font and its license', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    for (final name in [
      'Barlow-Regular.ttf',
      'Barlow-Medium.ttf',
      'Barlow-SemiBold.ttf',
      'Barlow-Bold.ttf',
      'BarlowSemiCondensed-SemiBold.ttf',
      'BarlowSemiCondensed-Bold.ttf',
    ]) {
      final font = await rootBundle.load('assets/fonts/$name');
      expect(font.lengthInBytes, greaterThan(0), reason: name);
    }
    expect(
      await rootBundle.loadString('assets/fonts/OFL.txt'),
      contains('SIL Open Font License'),
    );
  });

  test('text and action colors meet 4.5:1 contrast', () {
    final scheme = theme.colorScheme;
    final colors = theme.extension<AppThemeColors>()!;
    final pairs = <String, (Color, Color)>{
      'text on surface': (scheme.onSurface, scheme.surface),
      'muted text on surface': (colors.mutedInk, scheme.surface),
      'muted text on tint': (colors.mutedInk, colors.tint),
      'action on surface': (scheme.primary, scheme.surface),
      'action on tint': (scheme.primary, colors.tint),
      'text on action': (scheme.onPrimary, scheme.primary),
      'damage on surface': (colors.damage, scheme.surface),
      'text on damage': (colors.onDamage, colors.damage),
      'text on highlight': (colors.onHighlight, colors.highlight),
      'text on error container': (
        scheme.onErrorContainer,
        scheme.errorContainer,
      ),
      'damage on error container': (scheme.error, scheme.errorContainer),
      'camera text over a white car': (
        AppColors.surface,
        Color.alphaBlend(AppColors.photoScrim, Colors.white),
      ),
      'snack bar text': (
        theme.snackBarTheme.contentTextStyle!.color!,
        theme.snackBarTheme.backgroundColor!,
      ),
    };
    for (final MapEntry(:key, :value) in pairs.entries) {
      expect(
        _contrast(value.$1, value.$2),
        greaterThanOrEqualTo(4.5),
        reason: key,
      );
    }
  });

  testWidgets('buttons and icon buttons are at least 48 px tall', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Column(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Filled')),
              ElevatedButton(onPressed: () {}, child: const Text('Elevated')),
              OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
              TextButton(onPressed: () {}, child: const Text('Text')),
              IconButton(onPressed: () {}, icon: const Icon(Icons.close)),
            ],
          ),
        ),
      ),
    );
    for (final type in [
      FilledButton,
      ElevatedButton,
      OutlinedButton,
      TextButton,
      IconButton,
    ]) {
      expect(
        tester.getSize(find.byType(type)).height,
        greaterThanOrEqualTo(48),
        reason: '$type',
      );
    }
  });
}
