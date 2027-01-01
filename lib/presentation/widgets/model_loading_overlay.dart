import 'package:flutter/material.dart';
import 'package:autodentifyr/core/theme/app_colors.dart';
import 'package:autodentifyr/presentation/widgets/display_sized_asset_image.dart';

/// A loading overlay widget that displays model loading progress
class ModelLoadingOverlay extends StatelessWidget {
  const ModelLoadingOverlay({
    super.key,
    required this.loadingMessage,
    required this.downloadProgress,
  });

  final String loadingMessage;
  final double downloadProgress;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme.apply(
      bodyColor: AppColors.surface,
      displayColor: AppColors.surface,
    );
    return Container(
      color: AppColors.photoBackground,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            DisplaySizedAssetImage(
              asset: 'assets/app_icon.png',
              width: 120,
              height: 120,
              color: AppColors.surface,
            ),
            const SizedBox(height: 16),
            Text('Damage decoded', style: textTheme.titleLarge),
            const SizedBox(height: 32),
            Text(
              loadingMessage,
              style: textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (downloadProgress > 0) ...[
              const SizedBox(height: 24),
              SizedBox(
                width: 200,
                child: LinearProgressIndicator(
                  value: downloadProgress,
                  backgroundColor: AppColors.surface.withValues(alpha: .3),
                  valueColor: const AlwaysStoppedAnimation(AppColors.surface),
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${(downloadProgress * 100).toStringAsFixed(1)}%',
                style: textTheme.bodySmall,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
