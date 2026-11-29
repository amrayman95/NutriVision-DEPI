import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../../core/widgets/macro_badge.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';
import '../../../daily_diary/presentation/cubit/daily_diary_cubit.dart';
import '../../../smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';
import '../../domain/entities/food_item_entity.dart';
import '../cubit/gram_calculator_cubit.dart';
import '../widgets/food_image_widget.dart';

class FoodDetailsCalculatorScreen extends StatefulWidget {
  const FoodDetailsCalculatorScreen({
    super.key,
    required this.food,
    this.initialSlot,
    this.initialGrams,
    this.customTitleAr,
    this.recommendationNoteAr,
  });

  final FoodItemEntity food;
  final MealSlot? initialSlot;
  final double? initialGrams;
  final String? customTitleAr;
  final String? recommendationNoteAr;

  @override
  State<FoodDetailsCalculatorScreen> createState() =>
      _FoodDetailsCalculatorScreenState();
}

class _FoodDetailsCalculatorScreenState
    extends State<FoodDetailsCalculatorScreen> {
  late MealSlot _selectedSlot;
  late final TextEditingController _gramsController;

  @override
  void initState() {
    super.initState();
    _selectedSlot = widget.initialSlot ?? MealSlot.lunch;
    final firstUnit = widget.food.availableUnits.first;
    final initialGrams = widget.initialGrams ??
        (firstUnit.gramsPerUnit == 1 ? 100.0 : firstUnit.gramsPerUnit);
    _gramsController =
        TextEditingController(text: initialGrams.round().toString());
  }

  @override
  void dispose() {
    _gramsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final displayTitle = widget.customTitleAr ?? widget.food.nameAr;

    return BlocProvider(
      create: (_) => GramCalculatorCubit(
        widget.food,
        initialGrams: widget.initialGrams,
      ),
      child: Scaffold(
        backgroundColor: context.bgColor,
        appBar: AppBar(
          title: Text(
            displayTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          actions: [
            BlocBuilder<SmartAlternativeCubit, SmartAlternativeState>(
              builder: (context, altState) {
                final isFav = altState.isFavorite(widget.food.id);
                return IconButton(
                  key: const Key('details_favorite_button'),
                  tooltip: isFav ? 'إزالة من المفضلة' : 'إضافة للمفضلة',
                  icon: Icon(
                    isFav
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color:
                        isFav ? AppColors.fats : context.textSecondaryColor,
                  ),
                  onPressed: () async {
                    final added = await context
                        .read<SmartAlternativeCubit>()
                        .toggleFavorite(widget.food);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          added
                              ? 'تمت إضافة "${widget.food.nameAr}" إلى المفضلة'
                              : 'تمت إزالة "${widget.food.nameAr}" من المفضلة',
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ],
        ),
        body: BlocBuilder<GramCalculatorCubit, GramCalculatorState>(
          builder: (context, state) {
            final cubit = context.read<GramCalculatorCubit>();

            return Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(AppDimensions.screenPadding),
                    children: [
                      FoodHeroBanner(
                        food: widget.food,
                        displayTitle: displayTitle,
                      ),
                      const SizedBox(height: 12),
                      if (widget.recommendationNoteAr != null &&
                          widget.recommendationNoteAr!.isNotEmpty) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.primaryGlow,
                            borderRadius: BorderRadius.circular(
                              AppDimensions.buttonBorderRadius,
                            ),
                            border: Border.all(
                              color: AppColors.primary.withValues(alpha: 0.5),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                color: AppColors.primary,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  widget.recommendationNoteAr!,
                                  style: Theme.of(context)
                                      .textTheme
                                      .bodySmall
                                      ?.copyWith(
                                        color: context.textPrimaryColor,
                                        fontWeight: FontWeight.w600,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      // Total calories & macros live card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.cardBorderRadius,
                          ),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Column(
                          children: [
                            Text(
                              displayTitle,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: context.textPrimaryColor,
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              '${state.calories.round()} سعرة حرارية',
                              key: const Key('gram_calc_calories'),
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineMedium
                                  ?.copyWith(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                            ),
                            Text(
                              'للوزن الإجمالي: ${state.totalGrams.round()} جم',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: context.textSecondaryColor),
                            ),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: MacroBadge(
                                    label: 'بروتين',
                                    grams: state.proteinGrams,
                                    color: AppColors.protein,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: MacroBadge(
                                    label: 'كارب',
                                    grams: state.carbsGrams,
                                    color: AppColors.carbs,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: MacroBadge(
                                    label: 'دهون',
                                    grams: state.fatsGrams,
                                    color: AppColors.fats,
                                  ),
                                ),
                              ],
                            ),
                            if (widget.food.fiberPer100g > 0) ...[
                              const SizedBox(height: 10),
                              Text(
                                'الألياف الغذائية: ${state.fiberGrams.toStringAsFixed(1)} جم',
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: context.textSecondaryColor,
                                    ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Unit selection ChoiceChips
                      Text(
                        'وحدة القياس',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final unit in widget.food.availableUnits)
                            ChoiceChip(
                              label: Text(unit.labelAr),
                              selected: state.selectedUnit == unit,
                              selectedColor: AppColors.primary,
                              backgroundColor: context.surfaceColor,
                              checkmarkColor: AppColors.onPrimary,
                              labelStyle: TextStyle(
                                color: state.selectedUnit == unit
                                    ? AppColors.onPrimary
                                    : context.textPrimaryColor,
                              ),
                              side: BorderSide(
                                color: state.selectedUnit == unit
                                    ? AppColors.primary
                                    : context.borderColor,
                              ),
                              onSelected: (_) {
                                cubit.selectUnit(unit);
                                final newTotal = unit.gramsPerUnit == 1
                                    ? 100
                                    : unit.gramsPerUnit.round();
                                _gramsController.text = newTotal.toString();
                              },
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Quantity/Grams slider + TextField
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: context.surfaceColor,
                          borderRadius: BorderRadius.circular(
                            AppDimensions.cardBorderRadius,
                          ),
                          border: Border.all(color: context.borderColor),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    state.selectedUnit.gramsPerUnit == 1
                                        ? 'الكمية بالجرام'
                                        : 'عدد الوحدات (${state.selectedUnit.labelAr})',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  state.selectedUnit.gramsPerUnit == 1
                                      ? '${state.quantity.round()} جم'
                                      : '${state.quantity.toStringAsFixed(1)} ×',
                                  style: const TextStyle(
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: state.selectedUnit.gramsPerUnit == 1
                                  ? state.quantity.clamp(10, 500)
                                  : state.quantity.clamp(0.5, 6.0),
                              min: state.selectedUnit.gramsPerUnit == 1 ? 10 : 0.5,
                              max:
                                  state.selectedUnit.gramsPerUnit == 1 ? 500 : 6,
                              divisions: state.selectedUnit.gramsPerUnit == 1
                                  ? 49
                                  : 11,
                              activeColor: AppColors.primary,
                              onChanged: (v) {
                                cubit.updateQuantity(v);
                                _gramsController.text =
                                    (v * state.selectedUnit.gramsPerUnit)
                                        .round()
                                        .toString();
                              },
                            ),
                            const SizedBox(height: 6),
                            TextField(
                              controller: _gramsController,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'أو أدخل الوزن بالجرام مباشرة',
                                suffixText: 'جم',
                              ),
                              onChanged: (value) {
                                final grams = double.tryParse(value);
                                if (grams != null) {
                                  cubit.setTotalGramsDirectly(grams);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Meal Slot selector
                      Text(
                        'أضف إلى وجبة',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final slot in MealSlot.values)
                            ChoiceChip(
                              label: Text(slot.labelAr),
                              selected: _selectedSlot == slot,
                              selectedColor: AppColors.primary,
                              backgroundColor: context.surfaceColor,
                              checkmarkColor: AppColors.onPrimary,
                              labelStyle: TextStyle(
                                color: _selectedSlot == slot
                                    ? AppColors.onPrimary
                                    : context.textPrimaryColor,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedSlot = slot),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: CustomPrimaryButton(
                    label: 'إضافة إلى يومياتي',
                    icon: Icons.add_circle_outline_rounded,
                    onPressed: state.totalGrams <= 0
                        ? null
                        : () async {
                            await context.read<DailyDiaryCubit>().addFoodItem(
                                  food: widget.food,
                                  grams: state.totalGrams,
                                  slot: _selectedSlot,
                                );
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'تمت إضافة ${widget.food.nameAr} إلى ${_selectedSlot.labelAr}',
                                ),
                              ),
                            );
                          },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
