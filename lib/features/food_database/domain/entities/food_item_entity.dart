import 'package:equatable/equatable.dart';

enum FoodCategory {
  all('الكل'),
  egyptian('أكلات مصرية وعربية'),
  bakery('مخبوزات وحبوب'),
  protein('بروتينات ولحوم'),
  dairy('ألبان وأجبان'),
  fruitsVeg('فواكه وخضار'),
  fatsNuts('مكسرات وزيوت'),
  fastFood('وجبات سريعة وعالمية'),
  drinksSnacks('مشروبات وحلويات'),
  customMeals('وجباتي المجمعة');

  const FoodCategory(this.labelAr);
  final String labelAr;
}

class PortionUnit extends Equatable {
  const PortionUnit({
    required this.labelAr,
    required this.gramsPerUnit,
  });

  factory PortionUnit.fromJson(Map<String, dynamic> json) {
    return PortionUnit(
      labelAr: json['labelAr'] as String? ?? 'جرام',
      gramsPerUnit: (json['gramsPerUnit'] as num?)?.toDouble() ?? 1.0,
    );
  }

  final String labelAr;
  final double gramsPerUnit;

  Map<String, dynamic> toJson() => {
        'labelAr': labelAr,
        'gramsPerUnit': gramsPerUnit,
      };

  @override
  List<Object?> get props => [labelAr, gramsPerUnit];
}

class FoodItemEntity extends Equatable {
  const FoodItemEntity({
    required this.id,
    required this.nameAr,
    this.nameEn,
    required this.category,
    required this.caloriesPer100g,
    required this.proteinPer100g,
    required this.carbsPer100g,
    required this.fatsPer100g,
    this.fiberPer100g = 0.0,
    required this.availableUnits,
    this.isCustomMeal = false,
    this.ingredientsSummary,
  });

  factory FoodItemEntity.fromJson(Map<String, dynamic> json) {
    final unitsRaw = json['availableUnits'] as List<dynamic>? ?? const [];
    final rawCat = json['category'] as String? ?? 'egyptian';
    return FoodItemEntity(
      id: json['id'] as String,
      nameAr: json['nameAr'] as String,
      nameEn: json['nameEn'] as String?,
      category: FoodCategory.values.where((c) => c.name == rawCat).firstOrNull ??
          FoodCategory.egyptian,
      caloriesPer100g: (json['caloriesPer100g'] as num).toDouble(),
      proteinPer100g: (json['proteinPer100g'] as num).toDouble(),
      carbsPer100g: (json['carbsPer100g'] as num).toDouble(),
      fatsPer100g: (json['fatsPer100g'] as num).toDouble(),
      fiberPer100g: (json['fiberPer100g'] as num?)?.toDouble() ?? 0.0,
      availableUnits: unitsRaw
          .map((e) => PortionUnit.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(growable: false),
      isCustomMeal: json['isCustomMeal'] as bool? ?? false,
      ingredientsSummary: json['ingredientsSummary'] as String?,
    );
  }

  final String id;
  final String nameAr;
  final String? nameEn;
  final FoodCategory category;
  final double caloriesPer100g;
  final double proteinPer100g;
  final double carbsPer100g;
  final double fatsPer100g;
  final double fiberPer100g;
  final List<PortionUnit> availableUnits;
  final bool isCustomMeal;
  final String? ingredientsSummary;

  Map<String, dynamic> toJson() => {
        'id': id,
        'nameAr': nameAr,
        'nameEn': nameEn,
        'category': category.name,
        'caloriesPer100g': caloriesPer100g,
        'proteinPer100g': proteinPer100g,
        'carbsPer100g': carbsPer100g,
        'fatsPer100g': fatsPer100g,
        'fiberPer100g': fiberPer100g,
        'availableUnits': availableUnits.map((e) => e.toJson()).toList(),
        'isCustomMeal': isCustomMeal,
        'ingredientsSummary': ingredientsSummary,
      };

  @override
  List<Object?> get props => [
        id,
        nameAr,
        nameEn,
        category,
        caloriesPer100g,
        proteinPer100g,
        carbsPer100g,
        fatsPer100g,
        fiberPer100g,
        availableUnits,
        isCustomMeal,
        ingredientsSummary,
      ];
}
