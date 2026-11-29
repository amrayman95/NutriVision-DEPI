import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';
import '../../../smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';
import '../../domain/entities/food_item_entity.dart';
import '../cubit/food_search_cubit.dart';
import 'custom_meal_builder_screen.dart';
import 'food_details_calculator_screen.dart';

class FoodSearchScreen extends StatefulWidget {
  const FoodSearchScreen({
    super.key,
    this.initialSlot,
  });

  final MealSlot? initialSlot;

  @override
  State<FoodSearchScreen> createState() => _FoodSearchScreenState();
}

class _FoodSearchScreenState extends State<FoodSearchScreen> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(
        title: const Text('قاعدة بيانات الأكلات'),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const CustomMealBuilderScreen(),
                ),
              );
            },
            icon: const Icon(
              Icons.restaurant_menu_rounded,
              color: AppColors.primary,
              size: 18,
            ),
            label: const Text(
              'وجبة مجمعة',
              style: TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: BlocBuilder<FoodSearchCubit, FoodSearchState>(
        builder: (context, state) {
          final cubit = context.read<FoodSearchCubit>();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  8,
                  AppDimensions.screenPadding,
                  10,
                ),
                child: CustomTextField(
                  key: const Key('food_search_input'),
                  controller: _searchController,
                  hintText:
                      'ابحث في أكثر من 3000 صنف (دجاج، سلمون، تفاح، أرز، بيتزا...)',
                  prefixIcon: Icons.search_rounded,
                  suffixIcon: state.query.isNotEmpty
                      ? IconButton(
                          onPressed: () {
                            _searchController.clear();
                            cubit.onQueryChanged('');
                          },
                          icon: Icon(
                            Icons.close_rounded,
                            color: context.textSecondaryColor,
                          ),
                        )
                      : null,
                  onChanged: cubit.onQueryChanged,
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimensions.screenPadding,
                  ),
                  itemCount: FoodCategory.values.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final category = FoodCategory.values[index];
                    final selected = state.selectedCategory == category;
                    return FilterChip(
                      selected: selected,
                      label: Text(category.labelAr),
                      selectedColor: AppColors.primary,
                      backgroundColor: context.surfaceColor,
                      checkmarkColor: AppColors.onPrimary,
                      side: BorderSide(
                        color:
                            selected ? AppColors.primary : context.borderColor,
                      ),
                      labelStyle: TextStyle(
                        color: selected
                            ? AppColors.onPrimary
                            : context.textSecondaryColor,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w500,
                      ),
                      onSelected: (_) => cubit.selectCategory(category),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _buildResultsList(context, cubit, state),
              ),
            ],
          );
        },
      ),
    );
  }

  void _openFoodDetails(BuildContext context, FoodItemEntity food) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => FoodDetailsCalculatorScreen(
          food: food,
          initialSlot: widget.initialSlot,
        ),
      ),
    );
  }

  Widget _buildResultsList(
    BuildContext context,
    FoodSearchCubit cubit,
    FoodSearchState state,
  ) {
    final trimmedQuery = state.query.trim();
    final hasQuery = trimmedQuery.length >= 2;
    final hasLocal = state.results.isNotEmpty;
    final hasRemote = state.remoteResults.isNotEmpty;
    const hPad = AppDimensions.screenPadding;

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        if (hasQuery)
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(hPad, 8, hPad, 8),
            sliver: SliverToBoxAdapter(
              child: _AiLookupBanner(
                query: trimmedQuery,
                isLoading: state.isSearchingAi,
                errorText: state.aiError,
                onTap: cubit.searchGlobalWithAi,
              ),
            ),
          ),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(hPad, hasQuery ? 4 : 8, hPad, 8),
          sliver: SliverToBoxAdapter(
            child: Row(
              children: [
                Text(
                  trimmedQuery.isEmpty
                      ? '${state.results.length} صنف متاح'
                      : '${state.results.length} نتيجة محلية',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textSecondaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ],
            ),
          ),
        ),
        if (hasLocal)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: hPad),
            sliver: SliverList.separated(
              itemCount: state.results.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final food = state.results[index];
                return _FoodItemCard(
                  food: food,
                  onTap: () => _openFoodDetails(context, food),
                );
              },
            ),
          )
        else if (!hasRemote && !state.isSearchingRemote && !state.isSearchingAi)
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: hPad, vertical: 28),
            sliver: SliverToBoxAdapter(
              child: Center(
                child: Text(
                  hasQuery
                      ? 'لم نجد نتائج محلية — اضغط «بحث AI» بالأعلى لحساب أي أكلة في العالم فوراً!'
                      : 'لا توجد نتائج مطابقة لبحثك.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textSecondaryColor,
                      ),
                ),
              ),
            ),
          ),
        if (hasQuery && (state.isSearchingRemote || hasRemote)) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(hPad, 18, hPad, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  const Icon(
                    Icons.public_rounded,
                    size: 16,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'نتائج عالمية عبر الإنترنت',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.textPrimaryColor,
                          ),
                    ),
                  ),
                  if (state.isSearchingRemote)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.primary,
                      ),
                    ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: hPad),
            sliver: SliverList.separated(
              itemCount: state.remoteResults.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final food = state.remoteResults[index];
                return _FoodItemCard(
                  food: food,
                  onTap: () => _openFoodDetails(context, food),
                );
              },
            ),
          ),
        ],
        const SliverToBoxAdapter(child: SizedBox(height: 20)),
      ],
    );
  }
}

class _AiLookupBanner extends StatelessWidget {
  const _AiLookupBanner({
    required this.query,
    required this.isLoading,
    required this.onTap,
    this.errorText,
  });

  final String query;
  final bool isLoading;
  final VoidCallback onTap;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.primaryGlow,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.auto_awesome_rounded,
                color: AppColors.primary,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'مش لاقي "$query"؟ احسبها فوراً بالذكاء الاصطناعي من أي مطبخ عالمي',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                height: 36,
                child: ElevatedButton(
                  key: const Key('ai_global_search_button'),
                  onPressed: isLoading ? null : onTap,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(84, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  child: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.onPrimary,
                          ),
                        )
                      : const Text(
                          'بحث AI',
                          style: TextStyle(fontSize: 12),
                        ),
                ),
              ),
            ],
          ),
          if (errorText != null && errorText!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              errorText!,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.fats,
                    fontSize: 11,
                  ),
            ),
          ],
        ],
      ),
    );
  }
}

class _FoodItemCard extends StatelessWidget {
  const _FoodItemCard({
    required this.food,
    required this.onTap,
  });

  final FoodItemEntity food;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
      child: Container(
        padding: const EdgeInsets.all(14),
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
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: AppColors.primaryGlow,
                borderRadius:
                    BorderRadius.circular(AppDimensions.buttonBorderRadius),
              ),
              child: Icon(
                food.isCustomMeal
                    ? Icons.layers_rounded
                    : Icons.restaurant_rounded,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    food.nameAr,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: context.textPrimaryColor,
                        ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    food.ingredientsSummary ??
                        '${food.caloriesPer100g.round()} سعرة / 100 جم • بروتين ${food.proteinPer100g.toStringAsFixed(1)}جم',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: context.textSecondaryColor,
                        ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 4),
            BlocBuilder<SmartAlternativeCubit, SmartAlternativeState>(
              builder: (context, altState) {
                final isFav = altState.isFavorite(food.id);
                return IconButton(
                  key: Key('search_fav_${food.id}'),
                  tooltip: isFav ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                  onPressed: () async {
                    final added = await context
                        .read<SmartAlternativeCubit>()
                        .toggleFavorite(food);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added
                              ? 'تم حفظ "${food.nameAr}" في المفضلة'
                              : 'تمت إزالة "${food.nameAr}" من المفضلة',
                        ),
                      ),
                    );
                  },
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: isFav ? AppColors.fats : context.textSecondaryColor,
                    size: 20,
                  ),
                );
              },
            ),
            Icon(
              Icons.chevron_left_rounded,
              color: context.textSecondaryColor,
            ),
          ],
        ),
      ),
    );
  }
}
