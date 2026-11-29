import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/scanner_mode.dart';
import 'scanning_frame_overlay.dart';

/// Interactive loading overlay displayed while compressing/analyzing an image
/// or fetching OpenFoodFacts barcode data.
class AnalyzingLoadingOverlay extends StatelessWidget {
  const AnalyzingLoadingOverlay({
    super.key,
    required this.mode,
    required this.statusMessage,
    this.previewImageBytes,
  });

  final ScannerMode mode;
  final String statusMessage;
  final Uint8List? previewImageBytes;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        if (previewImageBytes != null)
          Image.memory(
            previewImageBytes!,
            fit: BoxFit.cover,
          )
        else
          ColoredBox(color: context.bgColor),
        ScanningFrameOverlay(
          mode: mode,
          isAnimating: true,
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: Padding(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: context.surfaceColor.withValues(alpha: 0.95),
                borderRadius:
                    BorderRadius.circular(AppDimensions.cardBorderRadius),
                border: Border.all(
                  color: context.borderColor,
                  width: AppDimensions.cardBorderWidth,
                ),
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 28,
                    height: 28,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          mode == ScannerMode.aiMealVision
                              ? 'الذكاء الاصطناعي يحلل وجبتك...'
                              : 'جاري البحث عن المنتج...',
                          style:
                              Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.textPrimaryColor,
                                  ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          statusMessage,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.textSecondaryColor,
                                  ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
