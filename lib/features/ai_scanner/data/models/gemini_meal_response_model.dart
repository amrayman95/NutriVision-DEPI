import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../../domain/entities/meal_ingredient_entity.dart';

class GeminiIngredientModel {
  const GeminiIngredientModel({
    required this.nameAr,
    this.nameEn,
    required this.estimatedGrams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
    required this.confidence,
  });

  factory GeminiIngredientModel.fromJson(Map<String, dynamic> json) {
    return GeminiIngredientModel(
      nameAr: (json['name_ar'] as String?)?.trim().isNotEmpty == true
          ? (json['name_ar'] as String).trim()
          : (json['name_en'] as String? ?? 'مكون غذائي'),
      nameEn: (json['name_en'] as String?)?.trim(),
      estimatedGrams: _toDouble(json['estimated_grams'], fallback: 100.0)
          .clamp(1.0, 5000.0),
      caloriesPer100g: _toDouble(json['calories_per_100g']).clamp(0.0, 2000.0),
      proteinPer100g: _toDouble(json['protein_per_100g']).clamp(0.0, 100.0),
      carbsPer100g: _toDouble(json['carbs_per_100g']).clamp(0.0, 100.0),
      fatsPer100g: _toDouble(json['fats_per_100g']).clamp(0.0, 100.0),
      confidence: _toDouble(json['confidence'], fallback: 0.85).clamp(0.0, 1.0),
    );
  }

  final String nameAr;
  final String? nameEn;
  final double estimatedGrams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;
  final double confidence;

  MealIngredientEntity toEntity(int index) {
    return MealIngredientEntity(
      id: 'ai_${index}_${nameAr.hashCode}',
      nameAr: nameAr,
      nameEn: nameEn,
      weightGrams: estimatedGrams,
      caloriesPer100g: caloriesPer100g,
      proteinPer100g: proteinPer100g,
      carbsPer100g: carbsPer100g,
      fatsPer100g: fatsPer100g,
      confidence: confidence,
    );
  }
}

class GeminiMealResponseModel {
  const GeminiMealResponseModel({
    required this.isFood,
    required this.mealNameAr,
    this.errorReasonAr,
    required this.ingredients,
  });

  /// Parses raw JSON text or markdown-fenced ```json ... ``` output from Gemini.
  factory GeminiMealResponseModel.fromRawText(String rawText) {
    final cleaned = _stripMarkdownCodeFences(rawText);
    final dynamic decoded = jsonDecode(cleaned);
    if (decoded is! Map<String, dynamic>) {
      throw const ServerException('استجابة الذكاء الاصطناعي غير صالحة.');
    }
    return GeminiMealResponseModel.fromJson(decoded);
  }

  factory GeminiMealResponseModel.fromJson(Map<String, dynamic> json) {
    final rawIngredients = json['ingredients'];
    final parsedIngredients = <GeminiIngredientModel>[];
    if (rawIngredients is List) {
      for (final item in rawIngredients) {
        if (item is Map<String, dynamic>) {
          parsedIngredients.add(GeminiIngredientModel.fromJson(item));
        } else if (item is Map) {
          parsedIngredients.add(
            GeminiIngredientModel.fromJson(Map<String, dynamic>.from(item)),
          );
        }
      }
    }

    return GeminiMealResponseModel(
      isFood: json['is_food'] is bool ? json['is_food'] as bool : true,
      mealNameAr: (json['meal_name_ar'] as String?)?.trim().isNotEmpty == true
          ? (json['meal_name_ar'] as String).trim()
          : 'وجبة محللة بالذكاء الاصطناعي',
      errorReasonAr: (json['error_reason_ar'] as String?)?.trim(),
      ingredients: parsedIngredients,
    );
  }

  final bool isFood;
  final String mealNameAr;
  final String? errorReasonAr;
  final List<GeminiIngredientModel> ingredients;

  AnalyzedMealEntity toEntity({
    Uint8List? imageBytes,
    bool isDemoResult = false,
  }) {
    if (!isFood || ingredients.isEmpty) {
      throw UnclearImageException(
        errorReasonAr?.isNotEmpty == true
            ? errorReasonAr!
            : 'لم يتم اكتشاف طعام واضح في الصورة. حاول التقاط الصورة من زاوية أقرب وفي إضاءة جيدة.',
      );
    }

    return AnalyzedMealEntity(
      mealNameAr: mealNameAr,
      source: MealAnalysisSource.aiVision,
      ingredients: [
        for (var i = 0; i < ingredients.length; i++) ingredients[i].toEntity(i),
      ],
      imageBytes: imageBytes,
      isDemoResult: isDemoResult,
    );
  }
}

String _stripMarkdownCodeFences(String text) {
  var result = text.trim();
  if (result.startsWith('```')) {
    final firstNewLine = result.indexOf('\n');
    if (firstNewLine != -1) {
      result = result.substring(firstNewLine + 1);
    }
    if (result.endsWith('```')) {
      result = result.substring(0, result.length - 3);
    }
  }
  return result.trim();
}

double _toDouble(dynamic value, {double fallback = 0.0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value.trim()) ?? fallback;
  return fallback;
}
