import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../../domain/entities/meal_ingredient_entity.dart';

class OpenFoodFactsProductModel {
  const OpenFoodFactsProductModel({
    required this.barcode,
    required this.name,
    this.brand,
    this.imageUrl,
    required this.defaultWeightGrams,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
  });

  factory OpenFoodFactsProductModel.fromJson(
    Map<String, dynamic> json, {
    required String barcode,
  }) {
    final status = json['status'];
    final productRaw = json['product'];
    if (status != 1 || productRaw is! Map) {
      throw const ProductNotFoundException();
    }

    final product = Map<String, dynamic>.from(productRaw);
    final nameAr = (product['product_name_ar'] as String?)?.trim();
    final nameDefault = (product['product_name'] as String?)?.trim();
    final brand = (product['brands'] as String?)?.trim();
    final resolvedName = (nameAr != null && nameAr.isNotEmpty)
        ? nameAr
        : (nameDefault != null && nameDefault.isNotEmpty)
            ? nameDefault
            : (brand != null && brand.isNotEmpty)
                ? brand
                : 'منتج غذائي ($barcode)';

    final nutrimentsRaw = product['nutriments'];
    final nutriments = nutrimentsRaw is Map
        ? Map<String, dynamic>.from(nutrimentsRaw)
        : <String, dynamic>{};

    var kcal = _parseDouble(nutriments['energy-kcal_100g']);
    if (kcal == null) {
      final kj = _parseDouble(nutriments['energy-kj_100g']) ??
          _parseDouble(nutriments['energy_100g']);
      if (kj != null) {
        kcal = kj / 4.184;
      }
    }

    final protein = _parseDouble(nutriments['proteins_100g']) ?? 0.0;
    final carbs = _parseDouble(nutriments['carbohydrates_100g']) ?? 0.0;
    final fats = _parseDouble(nutriments['fat_100g']) ?? 0.0;
    final resolvedCalories =
        kcal ?? ((protein * 4.0) + (carbs * 4.0) + (fats * 9.0));

    final servingQty = _parseDouble(product['serving_quantity']);
    final productQty = _parseDouble(product['product_quantity']);
    final defaultWeight = (servingQty != null && servingQty > 0)
        ? servingQty
        : (productQty != null && productQty > 0 && productQty <= 500)
            ? productQty
            : 100.0;

    return OpenFoodFactsProductModel(
      barcode: barcode,
      name: resolvedName,
      brand: brand?.isNotEmpty == true ? brand : null,
      imageUrl: (product['image_front_url'] as String?)?.trim(),
      defaultWeightGrams: defaultWeight.clamp(1.0, 5000.0),
      caloriesPer100g: resolvedCalories.clamp(0.0, 2000.0),
      proteinPer100g: protein.clamp(0.0, 100.0),
      carbsPer100g: carbs.clamp(0.0, 100.0),
      fatsPer100g: fats.clamp(0.0, 100.0),
    );
  }

  final String barcode;
  final String name;
  final String? brand;
  final String? imageUrl;
  final double defaultWeightGrams;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;

  AnalyzedMealEntity toEntity() {
    final displayTitle =
        brand != null && !name.contains(brand!) ? '$name ($brand)' : name;

    return AnalyzedMealEntity(
      mealNameAr: displayTitle,
      source: MealAnalysisSource.barcode,
      barcode: barcode,
      imageUrl: imageUrl,
      ingredients: [
        MealIngredientEntity(
          id: 'barcode_$barcode',
          nameAr: name,
          nameEn: brand,
          weightGrams: defaultWeightGrams,
          caloriesPer100g: caloriesPer100g,
          proteinPer100g: proteinPer100g,
          carbsPer100g: carbsPer100g,
          fatsPer100g: fatsPer100g,
          confidence: 1.0,
        ),
      ],
    );
  }
}

double? _parseDouble(dynamic value) {
  if (value is num) return value.toDouble();
  if (value is String) {
    final match = RegExp(r'[\d.]+').firstMatch(value);
    if (match != null) {
      return double.tryParse(match.group(0)!);
    }
  }
  return null;
}
