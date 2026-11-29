import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/scanner_mode.dart';

/// Top segmented toggle switching between AI Meal Vision and Barcode Scanner.
class ScannerModeToggle extends StatelessWidget {
  const ScannerModeToggle({
    super.key,
    required this.selectedMode,
    required this.onModeChanged,
    this.enabled = true,
  });

  final ScannerMode selectedMode;
  final ValueChanged<ScannerMode> onModeChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(
          color: context.borderColor,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: _ToggleSegment(
              key: const Key('mode_toggle_ai'),
              label: 'تصوير وجبة بالـ AI',
              icon: Icons.auto_awesome_rounded,
              isSelected: selectedMode == ScannerMode.aiMealVision,
              onTap: enabled
                  ? () => onModeChanged(ScannerMode.aiMealVision)
                  : null,
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: _ToggleSegment(
              key: const Key('mode_toggle_barcode'),
              label: 'مسح باركود',
              icon: Icons.qr_code_scanner_rounded,
              isSelected: selectedMode == ScannerMode.barcodeScanner,
              onTap: enabled
                  ? () => onModeChanged(ScannerMode.barcodeScanner)
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  const _ToggleSegment({
    super.key,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: isSelected
                  ? AppColors.onPrimary
                  : context.textSecondaryColor,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isSelected
                          ? AppColors.onPrimary
                          : context.textSecondaryColor,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
