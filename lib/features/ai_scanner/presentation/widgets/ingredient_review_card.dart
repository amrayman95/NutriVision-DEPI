import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimensions.dart';
import '../../domain/entities/meal_ingredient_entity.dart';

/// Card showing a detected ingredient with live gram weight editing and
/// unified macro breakdown (Protein, Carbs, Fats).
class IngredientReviewCard extends StatefulWidget {
  const IngredientReviewCard({
    super.key,
    required this.ingredient,
    required this.onWeightChanged,
    required this.onRemove,
  });

  final MealIngredientEntity ingredient;
  final ValueChanged<double> onWeightChanged;
  final VoidCallback onRemove;

  @override
  State<IngredientReviewCard> createState() => _IngredientReviewCardState();
}

class _IngredientReviewCardState extends State<IngredientReviewCard> {
  late final TextEditingController _weightController;
  final FocusNode _focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: _formatWeight(widget.ingredient.weightGrams),
    );
  }

  @override
  void didUpdateWidget(covariant IngredientReviewCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_focusNode.hasFocus &&
        oldWidget.ingredient.weightGrams != widget.ingredient.weightGrams) {
      final formatted = _formatWeight(widget.ingredient.weightGrams);
      if (_weightController.text != formatted) {
        _weightController.text = formatted;
      }
    }
  }

  @override
  void dispose() {
    _weightController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  String _formatWeight(double grams) {
    if (grams % 1 == 0) return grams.toInt().toString();
    return grams.toStringAsFixed(1);
  }

  void _stepWeight(double delta) {
    final updated = (widget.ingredient.weightGrams + delta).clamp(0.0, 5000.0);
    _weightController.text = _formatWeight(updated);
    widget.onWeightChanged(updated);
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.ingredient;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(AppDimensions.cardBorderRadius),
        border: Border.all(
          color: context.borderColor,
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.nameAr,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                            color: context.textPrimaryColor,
                          ),
                    ),
                    if (item.nameEn != null && item.nameEn!.isNotEmpty)
                      Text(
                        item.nameEn!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: context.textSecondaryColor,
                            ),
                      ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.primaryGlow,
                  borderRadius:
                      BorderRadius.circular(AppDimensions.buttonBorderRadius),
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.4),
                  ),
                ),
                child: Text(
                  '${item.calories.round()} سعرة',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.w700,
                      ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                key: Key('remove_ingredient_${item.id}'),
                onPressed: widget.onRemove,
                tooltip: 'حذف المكون',
                icon: Icon(
                  Icons.delete_outline_rounded,
                  color: context.textSecondaryColor,
                  size: 20,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Weight editing row
          Row(
            children: [
              Text(
                'الوزن:',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: context.textSecondaryColor,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 8),
              _StepButton(
                key: Key('decrement_weight_${item.id}'),
                icon: Icons.remove_rounded,
                onTap: () => _stepWeight(-10),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 112,
                child: TextField(
                  key: Key('weight_input_${item.id}'),
                  controller: _weightController,
                  focusNode: _focusNode,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  textAlign: TextAlign.center,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,1}')),
                  ],
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: context.textPrimaryColor,
                        fontWeight: FontWeight.w700,
                      ),
                  decoration: InputDecoration(
                    isDense: true,
                    suffixText: 'جم',
                    suffixStyle: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                  onChanged: (value) {
                    final parsed = double.tryParse(value);
                    if (parsed != null) {
                      widget.onWeightChanged(parsed);
                    }
                  },
                ),
              ),
              const SizedBox(width: 8),
              _StepButton(
                key: Key('increment_weight_${item.id}'),
                icon: Icons.add_rounded,
                onTap: () => _stepWeight(10),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Macros breakdown
          Row(
            children: [
              Expanded(
                child: _IngredientMacroTag(
                  label: 'بروتين',
                  grams: item.proteinGrams,
                  color: AppColors.protein,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _IngredientMacroTag(
                  label: 'كارب',
                  grams: item.carbsGrams,
                  color: AppColors.carbs,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _IngredientMacroTag(
                  label: 'دهون',
                  grams: item.fatsGrams,
                  color: AppColors.fats,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({
    super.key,
    required this.icon,
    required this.onTap,
  });

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: context.bgColor,
          borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
          border: Border.all(
            color: context.borderColor,
            width: AppDimensions.cardBorderWidth,
          ),
        ),
        child: Icon(
          icon,
          size: 18,
          color: context.textPrimaryColor,
        ),
      ),
    );
  }
}

class _IngredientMacroTag extends StatelessWidget {
  const _IngredientMacroTag({
    required this.label,
    required this.grams,
    required this.color,
  });

  final String label;
  final double grams;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        color: context.bgColor,
        borderRadius: BorderRadius.circular(AppDimensions.buttonBorderRadius),
        border: Border.all(
          color: color.withValues(alpha: 0.45),
          width: AppDimensions.cardBorderWidth,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '$label ${grams.toStringAsFixed(1)}جم',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: context.textPrimaryColor,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
