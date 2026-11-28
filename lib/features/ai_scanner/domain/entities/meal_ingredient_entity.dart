import 'package:equatable/equatable.dart';

/// Represents a single detected or scanned food item with per-100g nutritional
/// baselines so weight adjustments recalculate calories & macros dynamically.
class MealIngredientEntity extends Equatable {
  const MealIngredientEntity({
    required this.id,
    required this.nameAr,
    this.nameEn,
    required this.weightGrams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
    this.confidence = 1.0,
  });

  /// Builds an ingredient from total macro values for a given [weightGrams],
  /// normalizing safely to per-100g values.
  factory MealIngredientEntity.fromTotals({
    required String id,
    required String nameAr,
    String? nameEn,
    required double weightGrams,
    required double totalCalories,
    required double totalProteinGrams,
    required double totalCarbsGrams,
    required double totalFatsGrams,
    double confidence = 1.0,
  }) {
    final safeWeight = weightGrams <= 0 ? 100.0 : weightGrams;
    final factor = 100.0 / safeWeight;
    return MealIngredientEntity(
      id: id,
      nameAr: nameAr,
      nameEn: nameEn,
      weightGrams: weightGrams.clamp(0.0, 5000.0),
      caloriesPer100g: (totalCalories * factor).clamp(0.0, 2000.0),
      proteinPer100g: (totalProteinGrams * factor).clamp(0.0, 100.0),
      carbsPer100g: (totalCarbsGrams * factor).clamp(0.0, 100.0),
      fatsPer100g: (totalFatsGrams * factor).clamp(0.0, 100.0),
      confidence: confidence.clamp(0.0, 1.0),
    );
  }

  final String id;
  final String nameAr;
  final String? nameEn;
  final double weightGrams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;
  final double confidence;

  double get calories => (caloriesPer100g * weightGrams) / 100.0;
  double get proteinGrams => (proteinPer100g * weightGrams) / 100.0;
  double get carbsGrams => (carbsPer100g * weightGrams) / 100.0;
  double get fatsGrams => (fatsPer100g * weightGrams) / 100.0;

  MealIngredientEntity copyWithWeight(double newGrams) {
    final clamped = newGrams.clamp(0.0, 5000.0);
    return MealIngredientEntity(
      id: id,
      nameAr: nameAr,
      nameEn: nameEn,
      weightGrams: clamped,
      caloriesPer100g: caloriesPer100g,
      proteinPer100g: proteinPer100g,
      carbsPer100g: carbsPer100g,
      fatsPer100g: fatsPer100g,
      confidence: confidence,
    );
  }

  @override
  List<Object?> get props => [
        id,
        nameAr,
        nameEn,
        weightGrams,
        caloriesPer100g,
        proteinPer100g,
        carbsPer100g,
        fatsPer100g,
        confidence,
      ];
}
