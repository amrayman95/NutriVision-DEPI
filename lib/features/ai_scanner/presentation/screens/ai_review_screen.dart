import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../cubit/ai_scanner_cubit.dart';
import '../cubit/ai_scanner_state.dart';
import '../widgets/add_ingredient_dialog.dart';
import '../widgets/ingredient_review_card.dart';
import '../widgets/macros_summary_bar.dart';

/// Review & edit screen (supports both full-screen route and modal bottom sheet)
/// showing the captured meal photo, live-editable ingredient weights, macros,
/// and the Emerald "إضافة إلى يومياتي" CTA.
class AiReviewScreen extends StatelessWidget {
  const AiReviewScreen({
    super.key,
    required this.onAddToDiary,
    this.isBottomSheet = false,
  });

  final ValueChanged<AnalyzedMealEntity> onAddToDiary;
  final bool isBottomSheet;

  static Future<void> showAsBottomSheet(
    BuildContext context, {
    required AiScannerCubit cubit,
    required ValueChanged<AnalyzedMealEntity> onAddToDiary,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.bgColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.cardBorderRadius),
        ),
      ),
      builder: (sheetContext) {
        return BlocProvider.value(
          value: cubit,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.9,
            minChildSize: 0.55,
            maxChildSize: 0.96,
            builder: (_, scrollController) {
              return AiReviewScreen(
                isBottomSheet: true,
                onAddToDiary: (meal) {
                  Navigator.of(sheetContext).pop();
                  onAddToDiary(meal);
                },
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<AiScannerCubit, AiScannerState>(
      builder: (context, state) {
        if (state is! AiScannerSuccessWithIngredients) {
          return const SizedBox.shrink();
        }

        final meal = state.meal;
        final cubit = context.read<AiScannerCubit>();

        final body = Column(
          children: [
            if (isBottomSheet) ...[
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: context.borderColor,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(AppDimensions.screenPadding),
                children: [
                  _MealHeaderImage(meal: meal),
                  const SizedBox(height: 14),
                  if (meal.isDemoResult) ...[
                    _DemoModeBanner(
                      onActivateTap: () {
                        if (isBottomSheet && Navigator.of(context).canPop()) {
                          Navigator.of(context).pop();
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          meal.mealNameAr,
                          style: Theme.of(context)
                              .textTheme
                              .headlineSmall
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: context.textPrimaryColor,
                              ),
                        ),
                      ),
                      if (meal.barcode != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.surfaceColor,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.buttonBorderRadius,
                            ),
                            border: Border.all(color: context.borderColor),
                          ),
                          child: Text(
                            meal.barcode!,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(color: context.textSecondaryColor),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  MacrosSummaryBar(meal: meal),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'المكونات المكتشفة (${meal.ingredients.length})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.textPrimaryColor,
                                  ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'اضبط الوزن بالجرام',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style:
                              Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: context.textSecondaryColor,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (meal.ingredients.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: context.surfaceColor,
                        borderRadius: BorderRadius.circular(
                          AppDimensions.cardBorderRadius,
                        ),
                        border: Border.all(color: context.borderColor),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Icons.restaurant_menu_rounded,
                            color: context.textSecondaryColor,
                            size: 32,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'لا توجد مكونات حالياً. أضف مكوناً يدوياً للمتابعة.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: context.textSecondaryColor),
                          ),
                        ],
                      ),
                    )
                  else
                    for (final ingredient in meal.ingredients) ...[
                      IngredientReviewCard(
                        key: ValueKey(ingredient.id),
                        ingredient: ingredient,
                        onWeightChanged: (grams) =>
                            cubit.updateIngredientWeight(ingredient.id, grams),
                        onRemove: () => cubit.removeIngredient(ingredient.id),
                      ),
                      const SizedBox(height: 12),
                    ],
                  OutlinedButton.icon(
                    onPressed: () async {
                      final added = await AddIngredientDialog.show(context);
                      if (added != null) {
                        cubit.addManualIngredient(added);
                      }
                    },
                    icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                    label: const Text('إضافة مكون يدوياً'),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                12,
                AppDimensions.screenPadding,
                AppDimensions.screenPadding,
              ),
              decoration: BoxDecoration(
                color: context.bgColor,
                border: Border(
                  top: BorderSide(
                    color: context.borderColor,
                    width: AppDimensions.cardBorderWidth,
                  ),
                ),
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: AppDimensions.buttonHeight,
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    key: const Key('add_to_diary_button'),
                    onPressed: meal.ingredients.isEmpty
                        ? null
                        : () => onAddToDiary(meal),
                    icon: const Icon(Icons.check_circle_outline_rounded),
                    label: const Text('إضافة إلى يومياتي'),
                  ),
                ),
              ),
            ),
          ],
        );

        if (isBottomSheet) {
          return Material(
            color: context.bgColor,
            child: body,
          );
        }

        return Scaffold(
          backgroundColor: context.bgColor,
          appBar: AppBar(
            title: const Text('مراجعة نتائج التحليل'),
          ),
          body: body,
        );
      },
    );
  }
}

class _MealHeaderImage extends StatelessWidget {
  const _MealHeaderImage({required this.meal});

  final AnalyzedMealEntity meal;

  @override
  Widget build(BuildContext context) {
    Widget imageChild;
    if (meal.imageBytes != null && meal.imageBytes!.isNotEmpty) {
      imageChild = Image.memory(
        meal.imageBytes!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 190,
      );
    } else if (meal.imageUrl != null && meal.imageUrl!.isNotEmpty) {
      imageChild = Image.network(
        meal.imageUrl!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: 190,
        errorBuilder: (_, _, _) => _PlaceholderBanner(meal: meal),
      );
    } else {
      imageChild = _PlaceholderBanner(meal: meal);
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
      child: Container(
        height: 190,
        width: double.infinity,
        decoration: BoxDecoration(
          color: context.surfaceColor,
          borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
          border: Border.all(
            color: context.borderColor,
            width: AppDimensions.cardBorderWidth,
          ),
        ),
        child: imageChild,
      ),
    );
  }
}

class _PlaceholderBanner extends StatelessWidget {
  const _PlaceholderBanner({required this.meal});

  final AnalyzedMealEntity meal;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.surfaceColor,
      alignment: Alignment.center,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            meal.source == MealAnalysisSource.barcode
                ? Icons.qr_code_2_rounded
                : Icons.lunch_dining_rounded,
            size: 52,
            color: AppColors.primary,
          ),
          const SizedBox(height: 8),
          Text(
            meal.source == MealAnalysisSource.barcode
                ? 'منتج مسجل بالباركود'
                : 'صورة الوجبة الملتقطة',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: context.textSecondaryColor,
                ),
          ),
        ],
      ),
    );
  }
}

class _DemoModeBanner extends StatelessWidget {
  const _DemoModeBanner({this.onActivateTap});

  final VoidCallback? onActivateTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primaryGlow,
        borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            color: AppColors.primary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'وضع المعاينة التجريبي: الخدمة غير متصلة حالياً بمشروع Firebase، يرجى التحقق من التهيئة.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: context.textPrimaryColor,
                  ),
            ),
          ),
          if (onActivateTap != null) ...[
            const SizedBox(width: 6),
            TextButton(
              onPressed: onActivateTap,
              child: const Text(
                'إغلاق',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
