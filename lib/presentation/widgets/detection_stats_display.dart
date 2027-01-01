import 'package:flutter/material.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'estimate_disclaimer_icon.dart';

/// A widget that displays detection statistics (count and FPS)
class DetectionStatsDisplay extends StatelessWidget {
  const DetectionStatsDisplay({
    super.key,
    required this.detectionCount,
    required this.currentFps,
    required this.totalPriceEstimate,
    this.unpricedCount = 0,
  });

  final int detectionCount;
  final double currentFps;
  final double totalPriceEstimate;

  /// Detections that [totalPriceEstimate] leaves out.
  final int unpricedCount;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme.apply(
      bodyColor: AppColors.surface,
      displayColor: AppColors.surface,
    );
    final counts = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Detections: $detectionCount', style: textTheme.labelMedium),
        Text(
          'FPS: ${currentFps.toStringAsFixed(1)}',
          style: textTheme.bodySmall,
        ),
      ],
    );
    final total = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Total estimate', style: textTheme.labelMedium),
        Text(
          detectionCount > 0 && unpricedCount == detectionCount
              ? 'Not priced'
              : '\$${totalPriceEstimate.toStringAsFixed(0)}',
          style: textTheme.titleLarge,
        ),
        if (unpricedCount > 0 && unpricedCount < detectionCount)
          Text('$unpricedCount not priced', style: textTheme.bodySmall),
      ],
    );
    final largeText = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 6, 4, 6),
      decoration: BoxDecoration(
        color: AppColors.photoScrim,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (largeText)
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [counts, total],
              ),
            )
          else ...[
            counts,
            const SizedBox(width: 24),
            total,
          ],
          const SizedBox(width: 4),
          const EstimateDisclaimerIcon(
            color: AppColors.surface,
            tooltip: 'Estimate disclaimer',
          ),
        ],
      ),
    );
  }
}
