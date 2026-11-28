import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import 'meal_ingredient_entity.dart';

enum MealAnalysisSource {
  aiVision,
  barcode,
}

/// Complete analyzed meal or scanned packaged product ready for user review.
class AnalyzedMealEntity extends Equatable {
  const AnalyzedMealEntity({
    required this.mealNameAr,
    required this.source,
    required this.ingredients,
    this.imageBytes,
    this.imageUrl,
    this.barcode,
    this.isDemoResult = false,
  });

  final String mealNameAr;
  final MealAnalysisSource source;
  final List<MealIngredientEntity> ingredients;
  final Uint8List? imageBytes;
  final String? imageUrl;
  final String? barcode;
  final bool isDemoResult;

  double get totalWeightGrams =>
      ingredients.fold(0.0, (sum, item) => sum + item.weightGrams);

  double get totalCalories =>
      ingredients.fold(0.0, (sum, item) => sum + item.calories);

  double get totalProteinGrams =>
      ingredients.fold(0.0, (sum, item) => sum + item.proteinGrams);

  double get totalCarbsGrams =>
      ingredients.fold(0.0, (sum, item) => sum + item.carbsGrams);

  double get totalFatsGrams =>
      ingredients.fold(0.0, (sum, item) => sum + item.fatsGrams);

  AnalyzedMealEntity copyWith({
    String? mealNameAr,
    MealAnalysisSource? source,
    List<MealIngredientEntity>? ingredients,
    Uint8List? imageBytes,
    String? imageUrl,
    String? barcode,
    bool? isDemoResult,
  }) {
    return AnalyzedMealEntity(
      mealNameAr: mealNameAr ?? this.mealNameAr,
      source: source ?? this.source,
      ingredients: ingredients ?? this.ingredients,
      imageBytes: imageBytes ?? this.imageBytes,
      imageUrl: imageUrl ?? this.imageUrl,
      barcode: barcode ?? this.barcode,
      isDemoResult: isDemoResult ?? this.isDemoResult,
    );
  }

  @override
  List<Object?> get props => [
        mealNameAr,
        source,
        ingredients,
        imageBytes,
        imageUrl,
        barcode,
        isDemoResult,
      ];
}
