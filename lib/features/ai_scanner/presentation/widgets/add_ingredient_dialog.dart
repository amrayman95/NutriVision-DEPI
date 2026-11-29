import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/meal_ingredient_entity.dart';

/// Dialog allowing users to manually add a missed ingredient before saving.
class AddIngredientDialog extends StatefulWidget {
  const AddIngredientDialog({super.key});

  static Future<MealIngredientEntity?> show(BuildContext context) {
    return showDialog<MealIngredientEntity>(
      context: context,
      builder: (_) => const AddIngredientDialog(),
    );
  }

  @override
  State<AddIngredientDialog> createState() => _AddIngredientDialogState();
}

class _AddIngredientDialogState extends State<AddIngredientDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _weightController = TextEditingController(text: '100');
  final _caloriesController = TextEditingController(text: '120');
  final _proteinController = TextEditingController(text: '10');
  final _carbsController = TextEditingController(text: '12');
  final _fatsController = TextEditingController(text: '3');

  @override
  void dispose() {
    _nameController.dispose();
    _weightController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatsController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final weight = double.tryParse(_weightController.text) ?? 100.0;
    final calories = double.tryParse(_caloriesController.text) ?? 0.0;
    final protein = double.tryParse(_proteinController.text) ?? 0.0;
    final carbs = double.tryParse(_carbsController.text) ?? 0.0;
    final fats = double.tryParse(_fatsController.text) ?? 0.0;

    Navigator.of(context).pop(
      MealIngredientEntity(
        id: 'manual_${DateTime.now().microsecondsSinceEpoch}',
        nameAr: name,
        weightGrams: weight.clamp(1.0, 5000.0),
        caloriesPer100g: calories.clamp(0.0, 2000.0),
        proteinPer100g: protein.clamp(0.0, 100.0),
        carbsPer100g: carbs.clamp(0.0, 100.0),
        fatsPer100g: fats.clamp(0.0, 100.0),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.surfaceColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        side: BorderSide(
          color: context.borderColor,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      title: Text(
        'إضافة مكون يدوياً',
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: context.textPrimaryColor,
            ),
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'اسم المكون',
                  hintText: 'مثال: زيت زيتون',
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'يرجى إدخال اسم المكون';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _weightController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'الوزن (جم)'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextFormField(
                      controller: _caloriesController,
                      keyboardType: TextInputType.number,
                      decoration:
                          const InputDecoration(labelText: 'سعرات / 100جم'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _proteinController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'بروتين'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      controller: _carbsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'كارب'),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: TextFormField(
                      controller: _fatsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'دهون'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(
            'إلغاء',
            style: TextStyle(color: context.textSecondaryColor),
          ),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(120, 44),
            maximumSize: const Size(140, 44),
          ),
          child: const Text('إضافة'),
        ),
      ],
    );
  }
}
