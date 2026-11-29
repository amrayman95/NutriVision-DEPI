import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../../../core/widgets/custom_primary_button.dart';
import '../../../../core/widgets/custom_text_field.dart';
import '../../data/datasources/egyptian_food_local_datasource.dart';
import '../../domain/entities/food_item_entity.dart';
import '../cubit/food_search_cubit.dart';

class CustomMealBuilderScreen extends StatefulWidget {
  const CustomMealBuilderScreen({super.key});

  @override
  State<CustomMealBuilderScreen> createState() =>
      _CustomMealBuilderScreenState();
}

class _CustomMealBuilderScreenState extends State<CustomMealBuilderScreen> {
  final _nameController = TextEditingController(text: 'فطور الشوفان البروتيني');
  final List<({FoodItemEntity food, double grams})> _components = [
    (food: EgyptianFoodLocalDataSource.builtInFoods[14], grams: 100), // شوفان
    (food: EgyptianFoodLocalDataSource.builtInFoods[15], grams: 200), // لبن
    (food: EgyptianFoodLocalDataSource.builtInFoods[20], grams: 118), // موز
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  double get _totalCalories => _components.fold(
        0.0,
        (sum, c) => sum + (c.food.caloriesPer100g * c.grams / 100.0),
      );

  Future<void> _pickAndAddComponent() async {
    final selected = await showModalBottomSheet<FoodItemEntity>(
      context: context,
      backgroundColor: context.surfaceColor,
      builder: (sheetCtx) {
        final foods = EgyptianFoodLocalDataSource.builtInFoods;
        return ListView.separated(
          padding: const EdgeInsets.all(AppDimensions.screenPadding),
          itemCount: foods.length,
          separatorBuilder: (_, _) => Divider(color: sheetCtx.borderColor),
          itemBuilder: (_, idx) {
            final food = foods[idx];
            return ListTile(
              title: Text(food.nameAr),
              subtitle: Text('${food.caloriesPer100g.round()} سعرة / 100 جم'),
              trailing: const Icon(Icons.add_rounded, color: AppColors.primary),
              onTap: () => Navigator.of(sheetCtx).pop(food),
            );
          },
        );
      },
    );
    if (selected != null && mounted) {
      setState(() {
        _components.add((food: selected, grams: 100));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: context.bgColor,
      appBar: AppBar(title: const Text('تكوين وجبة مجمعة')),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              children: [
                CustomTextField(
                  controller: _nameController,
                  labelText: 'اسم الوجبة المجمعة',
                  prefixIcon: Icons.edit_rounded,
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: context.surfaceColor,
                    borderRadius:
                        BorderRadius.circular(AppDimensions.cardBorderRadius),
                    border: Border.all(color: context.borderColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('إجمالي سعرات الوجبة'),
                      Text(
                        '${_totalCalories.round()} سعرة',
                        style: const TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w800,
                          fontSize: 18,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                for (var i = 0; i < _components.length; i++) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: context.surfaceColor,
                      borderRadius: BorderRadius.circular(
                        AppDimensions.cardBorderRadius,
                      ),
                      border: Border.all(color: context.borderColor),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _components[i].food.nameAr,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${_components[i].grams.round()} جم • ${(_components[i].food.caloriesPer100g * _components[i].grams / 100).round()} سعرة',
                                style: TextStyle(
                                  color: context.textSecondaryColor,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              final next =
                                  (_components[i].grams - 20).clamp(10.0, 1000.0);
                              _components[i] =
                                  (food: _components[i].food, grams: next);
                            });
                          },
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
                        IconButton(
                          onPressed: () {
                            setState(() {
                              final next =
                                  (_components[i].grams + 20).clamp(10.0, 1000.0);
                              _components[i] =
                                  (food: _components[i].food, grams: next);
                            });
                          },
                          icon: const Icon(
                            Icons.add_circle_outline,
                            color: AppColors.primary,
                          ),
                        ),
                        IconButton(
                          onPressed: () =>
                              setState(() => _components.removeAt(i)),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.fats,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                OutlinedButton.icon(
                  onPressed: _pickAndAddComponent,
                  icon: const Icon(Icons.add_rounded, color: AppColors.primary),
                  label: const Text('إضافة مكون للوجبة'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppDimensions.screenPadding),
            child: CustomPrimaryButton(
              label: 'حفظ في وجباتي المجمعة',
              icon: Icons.bookmark_added_rounded,
              onPressed: _components.isEmpty ||
                      _nameController.text.trim().isEmpty
                  ? null
                  : () async {
                      await context.read<FoodSearchCubit>().saveCustomMeal(
                            nameAr: _nameController.text,
                            components: _components,
                          );
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('تم حفظ الوجبة المجمعة بنجاح!'),
                        ),
                      );
                    },
            ),
          ),
        ],
      ),
    );
  }
}
