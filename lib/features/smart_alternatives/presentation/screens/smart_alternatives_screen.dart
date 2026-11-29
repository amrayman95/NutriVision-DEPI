import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';
import '../../../daily_diary/presentation/cubit/daily_diary_cubit.dart';
import '../../../food_database/presentation/screens/food_details_calculator_screen.dart';
import '../../../food_database/presentation/widgets/food_image_widget.dart';
import '../../domain/entities/smart_swap_entity.dart';
import '../cubit/meal_recommendation_cubit.dart';
import '../cubit/smart_alternative_cubit.dart';

class SmartAlternativesScreen extends StatelessWidget {
  const SmartAlternativesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: context.bgColor,
        appBar: AppBar(
          title: const Text('المساعد الذكي والبدائل'),
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: context.textSecondaryColor,
            tabs: const [
              Tab(text: 'آكل إيه دلوقتي؟'),
              Tab(text: 'البدائل الذكية'),
              Tab(text: 'المفضلة'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _MacroFitTab(),
            _SmartSwapsTab(),
            _FavoritesTab(),
          ],
        ),
      ),
    );
  }
}

class _MacroFitTab extends StatelessWidget {
  const _MacroFitTab();

  void _openDetails(BuildContext context, MacroFitMealEntity rec) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailsCalculatorScreen(
          food: rec.baseFood,
          initialSlot: MealSlot.dinner,
          initialGrams: rec.recommendedGrams,
          customTitleAr: rec.titleAr,
          recommendationNoteAr: rec.subtitleAr,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MealRecommendationCubit, MealRecommendationState>(
      builder: (context, state) {
        return ListView(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: context.surfaceColor,
                borderRadius:
                    BorderRadius.circular(AppDimensions.cardBorderRadius),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: AppColors.primary,
                    size: 28,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'متبقي لك اليوم: ${state.remainingCalories.round()} سعرة',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: context.textPrimaryColor,
                          ),
                        ),
                        Text(
                          'وعجز بروتين: ${state.remainingProteinGrams.round()} جم — اضغط على أي وجبة للتفاصيل:',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textSecondaryColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final rec in state.recommendations) ...[
              InkWell(
                key: Key('macro_fit_card_${rec.id}'),
                onTap: () => _openDetails(context, rec),
                borderRadius:
                    BorderRadius.circular(AppDimensions.cardBorderRadius),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.cardBorderRadius),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          FoodImageWidget(food: rec.baseFood, size: 52),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              rec.titleAr,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.primaryGlow,
                              borderRadius: BorderRadius.circular(
                                AppDimensions.buttonBorderRadius,
                              ),
                            ),
                            child: Text(
                              '${rec.recommendedGrams.round()} جم • ${rec.calories.round()} سعرة',
                              style: const TextStyle(
                                color: AppColors.primary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          BlocBuilder<SmartAlternativeCubit,
                              SmartAlternativeState>(
                            builder: (context, altState) {
                              final isFav =
                                  altState.isFavorite(rec.baseFood.id);
                              return IconButton(
                                key: Key('rec_fav_${rec.id}'),
                                visualDensity: VisualDensity.compact,
                                tooltip: isFav
                                    ? 'إزالة من المفضلة'
                                    : 'إضافة للمفضلة',
                                onPressed: () async {
                                  final added = await context
                                      .read<SmartAlternativeCubit>()
                                      .toggleFavorite(rec.baseFood);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        added
                                            ? 'تم حفظ "${rec.baseFood.nameAr}" في المفضلة'
                                            : 'تمت إزالة "${rec.baseFood.nameAr}" من المفضلة',
                                      ),
                                    ),
                                  );
                                },
                                icon: Icon(
                                  isFav
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  color: isFav
                                      ? AppColors.fats
                                      : context.textSecondaryColor,
                                  size: 20,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        rec.subtitleAr,
                        style: TextStyle(
                          color: context.textSecondaryColor,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Row(
                        children: [
                          Icon(
                            Icons.open_in_new_rounded,
                            size: 13,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              'اضغط لقراءة التفاصيل وتعديل الوزن أو الوجبة',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: MacroBadge(
                              label: 'بروتين',
                              grams: rec.proteinGrams,
                              color: AppColors.protein,
                              compact: true,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: MacroBadge(
                              label: 'كارب',
                              grams: rec.carbsGrams,
                              color: AppColors.carbs,
                              compact: true,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: MacroBadge(
                              label: 'دهون',
                              grams: rec.fatsGrams,
                              color: AppColors.fats,
                              compact: true,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      CustomPrimaryButton(
                        label: 'أضف لليوميات فوراً',
                        icon: Icons.add_task_rounded,
                        onPressed: () async {
                          await context.read<DailyDiaryCubit>().addFoodItem(
                                food: rec.baseFood,
                                grams: rec.recommendedGrams,
                                slot: MealSlot.dinner,
                              );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'تمت إضافة ${rec.baseFood.nameAr} (${rec.recommendedGrams.round()} جم)',
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    );
  }
}

class _SmartSwapsTab extends StatelessWidget {
  const _SmartSwapsTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SmartAlternativeCubit, SmartAlternativeState>(
      builder: (context, state) {
        return ListView.separated(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          itemCount: state.swaps.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final swap = state.swaps[index];
            return InkWell(
              onTap: () => _showSideBySideSheet(context, swap),
              borderRadius:
                  BorderRadius.circular(AppDimensions.cardBorderRadius),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'بدلاً من: ${swap.originalNameAr}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.fats,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGlow,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.buttonBorderRadius,
                            ),
                          ),
                          child: Text(
                            'توفير ${swap.caloriesSaved.round()} سعرة',
                            style: const TextStyle(
                              color: AppColors.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        FoodImageWidget(food: swap.alternativeFood, size: 48),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'البديل الذكي: ${swap.alternativeFood.nameAr} (${swap.alternativeGrams.round()} جم)',
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                swap.reasonAr,
                                style: TextStyle(
                                  color: context.textSecondaryColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showSideBySideSheet(BuildContext context, SmartSwapEntity swap) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.bgColor,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimensions.cardBorderRadius),
        ),
      ),
      builder: (sheetCtx) {
        return Padding(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'مقارنة البديل الصحي',
                style: Theme.of(sheetCtx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ComparisonColumn(
                      title: 'الخيار المعتاد',
                      name: swap.originalNameAr,
                      calories: swap.originalCalories,
                      protein: swap.originalProtein,
                      fats: swap.originalFats,
                      accentColor: AppColors.fats,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ComparisonColumn(
                      title: 'البديل الصحي',
                      name: swap.alternativeFood.nameAr,
                      calories: swap.alternativeCalories,
                      protein: swap.alternativeProtein,
                      fats: swap.alternativeFats,
                      accentColor: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.buttonBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Text(
                  'توفير ${swap.caloriesSaved.round()} سعرة • دهون أقل بـ ${swap.fatsSaved.toStringAsFixed(1)} جم'
                  '${swap.proteinGain > 0 ? ' • +${swap.proteinGain.toStringAsFixed(1)} جم بروتين' : ''}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              CustomPrimaryButton(
                label: 'استبدال الآن وإضافة لليوميات',
                icon: Icons.swap_horiz_rounded,
                onPressed: () async {
                  await context.read<DailyDiaryCubit>().addFoodItem(
                        food: swap.alternativeFood,
                        grams: swap.alternativeGrams,
                        slot: MealSlot.snacks,
                      );
                  if (!sheetCtx.mounted) return;
                  Navigator.of(sheetCtx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'تم اعتماد البديل الصحي: ${swap.alternativeFood.nameAr}',
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ComparisonColumn extends StatelessWidget {
  const _ComparisonColumn({
    required this.title,
    required this.name,
    required this.calories,
    required this.protein,
    required this.fats,
    required this.accentColor,
  });

  final String title;
  final String name;
  final double calories;
  final double protein;
  final double fats;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(color: accentColor, width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: accentColor,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text('${calories.round()} سعرة'),
          Text(
            'بروتين: ${protein.toStringAsFixed(1)} جم',
            style: const TextStyle(color: AppColors.protein, fontSize: 12),
          ),
          Text(
            'دهون: ${fats.toStringAsFixed(1)} جم',
            style: const TextStyle(color: AppColors.fats, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SmartAlternativeCubit, SmartAlternativeState>(
      builder: (context, state) {
        if (state.favorites.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.favorite_border_rounded,
                    color: context.textSecondaryColor,
                    size: 54,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'قائمة المفضلة فارغة حالياً',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.textPrimaryColor,
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'اضغط على علامة القلب ♥ بجانب أي وجبة في "آكل إيه دلوقتي؟" أو "الأطعمة" لحفظها هنا والوصول إليها بسرعة.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondaryColor,
                        ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.separated(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          itemCount: state.favorites.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final food = state.favorites[index];
            return InkWell(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => FoodDetailsCalculatorScreen(food: food),
                  ),
                );
              },
              borderRadius:
                  BorderRadius.circular(AppDimensions.cardBorderRadius),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: context.surfaceColor,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.cardBorderRadius),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  children: [
                    FoodImageWidget(food: food, size: 48),
                    const SizedBox(width: 10),
                    IconButton(
                      key: Key('remove_fav_${food.id}'),
                      tooltip: 'إزالة من المفضلة',
                      onPressed: () async {
                        final cubit = context.read<SmartAlternativeCubit>();
                        await cubit.toggleFavorite(food);
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تمت إزالة "${food.nameAr}" من المفضلة'),
                            action: SnackBarAction(
                              label: 'تراجع',
                              textColor: AppColors.primary,
                              onPressed: () => cubit.toggleFavorite(food),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.favorite_rounded,
                        color: AppColors.fats,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            food.nameAr,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            '${food.caloriesPer100g.round()} سعرة / 100 جم • اضغط للتفاصيل',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.textSecondaryColor,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () async {
                        await context.read<DailyDiaryCubit>().addFoodItem(
                              food: food,
                              grams: 100,
                              slot: MealSlot.snacks,
                            );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('تمت إضافة ${food.nameAr} (100 جم)'),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(78, 40),
                      ),
                      child: const Text('إضافة'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}
