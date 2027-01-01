import 'dart:math' as math;

import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/models/photo_damage.dart';
import 'package:autodentifyr/presentation/widgets/estimate_disclaimer_icon.dart';
import 'package:autodentifyr/presentation/widgets/numbered_marker.dart';
import 'package:autodentifyr/presentation/widgets/photo_damage_markers.dart';
import 'package:flutter/material.dart';

/// The outcome of one photo check: the marked photo, a matching list and a
/// rough total.
class PhotoResultsView extends StatelessWidget {
  const PhotoResultsView({
    super.key,
    required this.photo,
    required this.photoSize,
    required this.damages,
    required this.reportKey,
    required this.onAnotherPhoto,
    required this.onShare,
    this.isSharing = false,
  });

  static const _maxContentWidth = 640.0;

  final ImageProvider photo;
  final Size photoSize;
  final List<PhotoDamage> damages;

  /// Marks the part that is shared as an image: photo, full list and total.
  final GlobalKey reportKey;
  final VoidCallback onAnotherPhoto;

  /// Receives the share button's position, which iPads need.
  final ValueChanged<Rect> onShare;
  final bool isSharing;

  @override
  Widget build(BuildContext context) {
    final hasPrices = damages.any((damage) => damage.estimate != null);
    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final width = math.min(constraints.maxWidth, _maxContentWidth);
              final photoHeight = math.min(
                width / photoSize.aspectRatio,
                math.max(constraints.maxHeight * .45, 180.0),
              );
              return SingleChildScrollView(
                child: Center(
                  child: SizedBox(
                    width: width,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Stack(
                          children: [
                            RepaintBoundary(
                              key: reportKey,
                              child: _Report(
                                photo: photo,
                                photoSize: photoSize,
                                photoHeight: photoHeight,
                                damages: damages,
                              ),
                            ),
                            // Outside the report, so it is never shared.
                            Positioned(
                              top: photoHeight - 60,
                              right: 12,
                              child: IconButton(
                                tooltip: 'Enlarge photo',
                                style: IconButton.styleFrom(
                                  backgroundColor: Theme.of(
                                    context,
                                  ).colorScheme.surface,
                                  fixedSize: const Size.square(48),
                                ),
                                onPressed: () => _enlarge(context),
                                icon: const Icon(Icons.open_in_full, size: 20),
                              ),
                            ),
                          ],
                        ),
                        if (hasPrices)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(
                                left: 8,
                                bottom: 12,
                              ),
                              child: TextButton(
                                onPressed: () =>
                                    showEstimateDisclaimerDialog(context),
                                child: const Text('About these prices'),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        _actions(context),
      ],
    );
  }

  Widget _actions(BuildContext context) {
    final colors = AppThemeColors.of(context);
    const size = Size(64, 54);
    final another = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: size,
        backgroundColor: colors.tint,
        foregroundColor: Theme.of(context).colorScheme.onSurface,
      ),
      onPressed: isSharing ? null : onAnotherPhoto,
      child: const Text('Another photo', textAlign: TextAlign.center),
    );
    final share = Builder(
      builder: (context) => FilledButton.icon(
        style: FilledButton.styleFrom(minimumSize: size),
        onPressed: isSharing
            ? null
            : () {
                final box = context.findRenderObject()! as RenderBox;
                onShare(box.localToGlobal(Offset.zero) & box.size);
              },
        icon: const Icon(Icons.ios_share, size: 22),
        label: const Text('Share'),
      ),
    );
    final stacked = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return SafeArea(
      top: false,
      minimum: const EdgeInsets.only(bottom: 16),
      child: Center(
        heightFactor: 1,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: _maxContentWidth),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: stacked
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [share, const SizedBox(height: 8), another],
                  )
                : Row(
                    children: [
                      Expanded(child: another),
                      const SizedBox(width: 12),
                      Expanded(child: share),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  void _enlarge(BuildContext context) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (context) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
          title: const Text('Photo'),
        ),
        body: SafeArea(
          child: InteractiveViewer(
            maxScale: 8,
            child: Center(
              child: PhotoWithMarkers(
                photo: photo,
                photoSize: photoSize,
                damages: damages,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _Report extends StatelessWidget {
  const _Report({
    required this.photo,
    required this.photoSize,
    required this.photoHeight,
    required this.damages,
  });

  final ImageProvider photo;
  final Size photoSize;
  final double photoHeight;
  final List<PhotoDamage> damages;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = AppThemeColors.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(color: colors.mutedInk);
    final count = damages.length;
    return ColoredBox(
      color: theme.colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: photoHeight,
            color: colors.tint,
            alignment: Alignment.center,
            child: PhotoWithMarkers(
              photo: photo,
              photoSize: photoSize,
              damages: damages,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    count == 0
                        ? 'No damage detected'
                        : '$count likely ${count == 1 ? 'damage' : 'damages'}',
                    style: theme.textTheme.headlineMedium,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  count == 0
                      ? 'This does not rule out damage. Check the vehicle, '
                            'or try a closer photo.'
                      : 'Check each one against the vehicle. '
                            'Detection can miss or misread damage.',
                  style: muted,
                ),
                const SizedBox(height: 6),
                for (final (index, damage) in damages.indexed) ...[
                  _DamageRow(number: index + 1, damage: damage),
                  const Divider(height: 1),
                ],
                ..._total(theme, muted),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _total(ThemeData theme, TextStyle? muted) {
    final prices = damages.map((damage) => damage.estimate).nonNulls.toList();
    if (prices.isEmpty) return const [];
    final unpriced = damages.length - prices.length;
    final total = prices.fold(0.0, (sum, price) => sum + price);
    return [
      const SizedBox(height: 16),
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        children: [
          Text(
            unpriced == 0 ? 'Rough total' : 'Rough total, $unpriced not priced',
            style: theme.textTheme.titleMedium,
          ),
          Text(_dollars(total), style: theme.textTheme.headlineMedium),
        ],
      ),
      const SizedBox(height: 2),
      Text('From fixed prices. Not a quote.', style: muted),
    ];
  }
}

class _DamageRow extends StatelessWidget {
  const _DamageRow({required this.number, required this.damage});

  final int number;
  final PhotoDamage damage;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final muted = textTheme.bodyMedium?.copyWith(
      color: AppThemeColors.of(context).mutedInk,
    );
    final price = switch (damage.estimate) {
      final estimate? => Text(
        _dollars(estimate),
        style: textTheme.titleMedium?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      null => Text('Not priced', style: muted),
    };
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 15),
        child: Row(
          children: [
            NumberedMarker(number: number),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(damage.name, style: textTheme.titleMedium),
                  Text(switch (damage.confidence) {
                    final confidence? =>
                      '${(confidence * 100).toStringAsFixed(0)}% confidence',
                    null => 'Confidence unavailable',
                  }, style: muted),
                  if (largeText) price,
                ],
              ),
            ),
            if (!largeText) ...[const SizedBox(width: 12), price],
          ],
        ),
      ),
    );
  }
}

String _dollars(double amount) => '\$${amount.toStringAsFixed(0)}';
