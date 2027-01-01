import 'dart:typed_data';

import 'package:autodentifyr/core/theme/theme.dart';
import 'package:autodentifyr/models/photo_damage.dart';
import 'package:autodentifyr/presentation/widgets/numbered_marker.dart';
import 'package:autodentifyr/presentation/widgets/photo_results_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import '../../fixtures/app_fonts.dart';

const _bumper = PhotoDamage(
  name: 'Front bumper dent',
  confidence: .7,
  estimate: 400,
  box: Rect.fromLTRB(.1, .2, .5, .6),
);
const _headlight = PhotoDamage(
  name: 'Headlight damage',
  confidence: .51,
  estimate: 350,
  box: Rect.fromLTRB(0, 0, .3, .1),
);
const _unpriced = PhotoDamage(name: 'Paint chip');

void main() {
  final photo = Uint8List.fromList(
    img.encodePng(img.Image(width: 20, height: 12)),
  );

  Future<GlobalKey> pump(
    WidgetTester tester,
    List<PhotoDamage> damages, {
    Size size = const Size(390, 844),
    double textScale = 1,
    VoidCallback? onAnotherPhoto,
    ValueChanged<Rect>? onShare,
    bool isSharing = false,
  }) async {
    await tester.runAsync(loadAppFonts);
    final reportKey = GlobalKey();
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: PhotoResultsView(
            photo: MemoryImage(photo),
            photoSize: const Size(20, 12),
            damages: damages,
            reportKey: reportKey,
            isSharing: isSharing,
            onAnotherPhoto: onAnotherPhoto ?? () {},
            onShare: onShare ?? (_) {},
          ),
        ),
      ),
    );
    return reportKey;
  }

  testWidgets('matches each numbered marker to a row and totals the prices', (
    tester,
  ) async {
    await pump(tester, [_bumper, _headlight]);
    expect(find.text('2 likely damages'), findsOneWidget);
    expect(
      find.text(
        'Check each one against the vehicle. '
        'Detection can miss or misread damage.',
      ),
      findsOneWidget,
    );
    expect(find.text('Front bumper dent'), findsOneWidget);
    expect(find.text('70% confidence'), findsOneWidget);
    expect(find.text(r'$400'), findsOneWidget);
    expect(find.text('Headlight damage'), findsOneWidget);
    expect(find.text(r'$350'), findsOneWidget);
    expect(find.text('Rough total'), findsOneWidget);
    expect(find.text(r'$750'), findsOneWidget);
    expect(find.text('From fixed prices. Not a quote.'), findsOneWidget);
    // One on the photo and one in the list.
    for (final number in ['1', '2']) {
      expect(find.widgetWithText(NumberedMarker, number), findsNWidgets(2));
    }
  });

  testWidgets('a type without a price is never counted as free', (
    tester,
  ) async {
    await pump(tester, [_bumper, _unpriced]);
    expect(find.text('Not priced'), findsOneWidget);
    expect(find.text('Confidence unavailable'), findsOneWidget);
    expect(find.text('Rough total, 1 not priced'), findsOneWidget);
    expect(find.text(r'$400'), findsNWidgets(2));
    // Without a position it is listed but not drawn on the photo.
    expect(find.widgetWithText(NumberedMarker, '2'), findsOneWidget);

    await pump(tester, [_unpriced]);
    expect(find.text('1 likely damage'), findsOneWidget);
    expect(find.textContaining('Rough total'), findsNothing);
    expect(find.textContaining(r'$'), findsNothing);
  });

  testWidgets('no detections does not claim an undamaged vehicle', (
    tester,
  ) async {
    await pump(tester, const []);
    expect(find.text('No damage detected'), findsOneWidget);
    expect(
      find.text(
        'This does not rule out damage. Check the vehicle, '
        'or try a closer photo.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Rough total'), findsNothing);
    expect(find.text('About these prices'), findsNothing);
  });

  testWidgets('offers the full disclaimer, a larger photo and both actions', (
    tester,
  ) async {
    var another = 0;
    Rect? origin;
    await pump(
      tester,
      [_bumper, _headlight],
      onAnotherPhoto: () => another++,
      onShare: (rect) => origin = rect,
    );
    await tester.tap(find.text('Another photo'));
    await tester.tap(find.text('Share'));
    expect(another, 1);
    expect(origin!.isEmpty, isFalse);

    await tester.ensureVisible(find.text('About these prices'));
    await tester.tap(find.text('About these prices'));
    await tester.pumpAndSettle();
    expect(find.textContaining('do not constitute a quote'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Enlarge photo'));
    await tester.tap(find.byTooltip('Enlarge photo'));
    await tester.pumpAndSettle();
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.byType(NumberedMarker), findsNWidgets(2));
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(find.text('2 likely damages'), findsOneWidget);
  });

  testWidgets('sharing covers the whole list, even below the fold', (
    tester,
  ) async {
    final damages = [
      for (var i = 1; i <= 20; i++) PhotoDamage(name: 'Damage $i', estimate: 1),
    ];
    final key = await pump(tester, damages);
    final report =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    expect(report.size.height, greaterThan(844));
    for (final text in [
      'Damage 20',
      r'$20',
      'From fixed prices. Not a quote.',
    ]) {
      expect(
        find.descendant(of: find.byKey(key), matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    expect(
      find.descendant(
        of: find.byKey(key),
        matching: find.byTooltip('Enlarge photo'),
      ),
      findsNothing,
    );
  });

  testWidgets('blocks a second share while one is being prepared', (
    tester,
  ) async {
    var shares = 0;
    await pump(tester, [_bumper], isSharing: true, onShare: (_) => shares++);
    await tester.tap(find.text('Share'), warnIfMissed: false);
    expect(shares, 0);
  });

  for (final (size, scale) in [
    (const Size(320, 568), 2.0),
    (const Size(844, 390), 1.0),
    (const Size(1024, 1366), 1.0),
  ]) {
    testWidgets('fits $size at ${scale}x text', (tester) async {
      await pump(
        tester,
        [_bumper, _headlight, _unpriced],
        size: size,
        textScale: scale,
      );
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('About these prices'));
      await tester.pump();
      expect(find.text('About these prices').hitTestable(), findsOneWidget);
      expect(find.text('Share').hitTestable(), findsOneWidget);
      expect(find.text('Another photo').hitTestable(), findsOneWidget);
    });
  }
}
