import 'package:equatable/equatable.dart';

import '../../../food_database/domain/entities/food_item_entity.dart';

/// Represents a Smart Swap pair comparing a calorie-dense option against a
/// healthier Egyptian alternative (Module 5 - Mostafa).
class SmartSwapEntity extends Equatable {
  const SmartSwapEntity({
    required this.id,
    required this.originalNameAr,
    required this.originalGrams,
    required this.originalCalories,
    required this.originalProtein,
    required this.originalFats,
    required this.alternativeFood,
    required this.alternativeGrams,
    required this.reasonAr,
  });

  final String id;
  final String originalNameAr;
  final double originalGrams;
  final double originalCalories;
  final double originalProtein;
  final double originalFats;
  final FoodItemEntity alternativeFood;
  final double alternativeGrams;
  final String reasonAr;

  double get alternativeCalories =>
      (alternativeFood.caloriesPer100g * alternativeGrams) / 100.0;

  double get alternativeProtein =>
      (alternativeFood.proteinPer100g * alternativeGrams) / 100.0;

  double get alternativeFats =>
      (alternativeFood.fatsPer100g * alternativeGrams) / 100.0;

  double get caloriesSaved => originalCalories - alternativeCalories;
  double get proteinGain => alternativeProtein - originalProtein;
  double get fatsSaved => originalFats - alternativeFats;

  @override
  List<Object?> get props => [
        id,
        originalNameAr,
        originalGrams,
        originalCalories,
        originalProtein,
        originalFats,
        alternativeFood,
        alternativeGrams,
        reasonAr,
      ];
}

/// Algorithmically scaled meal suggestion matching user's remaining macros.
class MacroFitMealEntity extends Equatable {
  const MacroFitMealEntity({
    required this.id,
    required this.titleAr,
    required this.subtitleAr,
    required this.baseFood,
    required this.recommendedGrams,
  });

  final String id;
  final String titleAr;
  final String subtitleAr;
  final FoodItemEntity baseFood;
  final double recommendedGrams;

  double get calories =>
      (baseFood.caloriesPer100g * recommendedGrams) / 100.0;
  double get proteinGrams =>
      (baseFood.proteinPer100g * recommendedGrams) / 100.0;
  double get carbsGrams =>
      (baseFood.carbsPer100g * recommendedGrams) / 100.0;
  double get fatsGrams =>
      (baseFood.fatsPer100g * recommendedGrams) / 100.0;

  @override
  List<Object?> get props =>
      [id, titleAr, subtitleAr, baseFood, recommendedGrams];
}
