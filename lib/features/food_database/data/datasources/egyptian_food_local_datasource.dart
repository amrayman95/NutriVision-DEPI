import 'dart:convert';

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/food_item_entity.dart';

/// Hybrid Egyptian & fitness food database with Hive + Firestore persistence
/// for user Custom Meals / Recipes (Module 3 - Shahd).
class EgyptianFoodLocalDataSource {
  const EgyptianFoodLocalDataSource(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
  }) : this._(
          storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
        );

  const EgyptianFoodLocalDataSource._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;

  static const String _customMealsKey = 'custom_meals_v1';

  static const PortionUnit _gramUnit =
      PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1);
  static const PortionUnit _spoonUnit =
      PortionUnit(labelAr: 'معلقة (15 جم)', gramsPerUnit: 15);
  static const PortionUnit _cupUnit =
      PortionUnit(labelAr: 'كوب (240 جم)', gramsPerUnit: 240);

  static const List<FoodItemEntity> builtInFoods = [
    FoodItemEntity(
      id: 'eg_taboon_bread',
      nameAr: 'رغيف عيش طابونة',
      nameEn: 'Egyptian Taboon Bread',
      category: FoodCategory.bakery,
      caloriesPer100g: 270,
      proteinPer100g: 9.0,
      carbsPer100g: 55.0,
      fatsPer100g: 1.5,
      fiberPer100g: 3.8,
      availableUnits: [
        PortionUnit(labelAr: 'رغيف (60 جم)', gramsPerUnit: 60),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'eg_baladi_bread',
      nameAr: 'رغيف عيش بلدي',
      nameEn: 'Egyptian Baladi Bread',
      category: FoodCategory.bakery,
      caloriesPer100g: 260,
      proteinPer100g: 9.2,
      carbsPer100g: 52.0,
      fatsPer100g: 1.4,
      fiberPer100g: 4.5,
      availableUnits: [
        PortionUnit(labelAr: 'رغيف (90 جم)', gramsPerUnit: 90),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'eg_fino_bread',
      nameAr: 'رغيف عيش فينو',
      nameEn: 'Fino Roll',
      category: FoodCategory.bakery,
      caloriesPer100g: 295,
      proteinPer100g: 8.5,
      carbsPer100g: 56.0,
      fatsPer100g: 3.8,
      fiberPer100g: 2.0,
      availableUnits: [
        PortionUnit(labelAr: 'رغيف (55 جم)', gramsPerUnit: 55),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'eg_foul_medames',
      nameAr: 'فول مدمس بالزيت الحار',
      nameEn: 'Foul Medames with Flaxseed Oil',
      category: FoodCategory.egyptian,
      caloriesPer100g: 138,
      proteinPer100g: 7.6,
      carbsPer100g: 17.5,
      fatsPer100g: 4.2,
      fiberPer100g: 5.1,
      availableUnits: [
        _gramUnit,
        _spoonUnit,
        PortionUnit(labelAr: 'طبق صغير (180 جم)', gramsPerUnit: 180),
      ],
    ),
    FoodItemEntity(
      id: 'eg_taameya',
      nameAr: 'طعمية مصرية مقلية',
      nameEn: 'Egyptian Taameya (Falafel)',
      category: FoodCategory.egyptian,
      caloriesPer100g: 315,
      proteinPer100g: 13.0,
      carbsPer100g: 31.0,
      fatsPer100g: 16.0,
      fiberPer100g: 4.9,
      availableUnits: [
        PortionUnit(labelAr: 'قرص (25 جم)', gramsPerUnit: 25),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'eg_koshary',
      nameAr: 'كشري مصري',
      nameEn: 'Egyptian Koshary',
      category: FoodCategory.egyptian,
      caloriesPer100g: 165,
      proteinPer100g: 5.2,
      carbsPer100g: 29.0,
      fatsPer100g: 3.2,
      fiberPer100g: 3.4,
      availableUnits: [
        _gramUnit,
        PortionUnit(labelAr: 'علبة وسط (350 جم)', gramsPerUnit: 350),
        _cupUnit,
      ],
    ),
    FoodItemEntity(
      id: 'eg_molokhia',
      nameAr: 'ملوخية مطبوخة',
      nameEn: 'Egyptian Molokhia',
      category: FoodCategory.egyptian,
      caloriesPer100g: 58,
      proteinPer100g: 3.0,
      carbsPer100g: 5.5,
      fatsPer100g: 2.8,
      fiberPer100g: 2.4,
      availableUnits: [_gramUnit, _cupUnit, _spoonUnit],
    ),
    FoodItemEntity(
      id: 'eg_qareesh_cheese',
      nameAr: 'جبنة قريش طازجة',
      nameEn: 'Egyptian Qareesh Cheese',
      category: FoodCategory.protein,
      caloriesPer100g: 98,
      proteinPer100g: 15.5,
      carbsPer100g: 2.5,
      fatsPer100g: 2.8,
      fiberPer100g: 0.0,
      availableUnits: [_gramUnit, _spoonUnit],
    ),
    FoodItemEntity(
      id: 'prot_chicken_breast',
      nameAr: 'صدور دجاج مشوية',
      nameEn: 'Grilled Chicken Breast',
      category: FoodCategory.protein,
      caloriesPer100g: 165,
      proteinPer100g: 31.0,
      carbsPer100g: 0.0,
      fatsPer100g: 3.6,
      fiberPer100g: 0.0,
      availableUnits: [
        _gramUnit,
        PortionUnit(labelAr: 'قطعة متوسطة (150 جم)', gramsPerUnit: 150),
      ],
    ),
    FoodItemEntity(
      id: 'prot_boiled_eggs',
      nameAr: 'بيض مسلوق',
      nameEn: 'Boiled Eggs',
      category: FoodCategory.protein,
      caloriesPer100g: 155,
      proteinPer100g: 12.6,
      carbsPer100g: 1.1,
      fatsPer100g: 10.6,
      fiberPer100g: 0.0,
      availableUnits: [
        PortionUnit(labelAr: 'بيضة (50 جم)', gramsPerUnit: 50),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'prot_tuna',
      nameAr: 'تونة مصفاة بالماء',
      nameEn: 'Drained Canned Tuna',
      category: FoodCategory.protein,
      caloriesPer100g: 116,
      proteinPer100g: 25.5,
      carbsPer100g: 0.0,
      fatsPer100g: 0.8,
      fiberPer100g: 0.0,
      availableUnits: [
        PortionUnit(labelAr: 'علبة (140 جم)', gramsPerUnit: 140),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'prot_grilled_beef',
      nameAr: 'لحم بقري مشوي قليل الدهن',
      nameEn: 'Lean Grilled Beef',
      category: FoodCategory.protein,
      caloriesPer100g: 215,
      proteinPer100g: 27.0,
      carbsPer100g: 0.0,
      fatsPer100g: 11.5,
      fiberPer100g: 0.0,
      availableUnits: [_gramUnit],
    ),
    FoodItemEntity(
      id: 'prot_tilapia',
      nameAr: 'سمك بلطي مشوي',
      nameEn: 'Grilled Tilapia',
      category: FoodCategory.protein,
      caloriesPer100g: 128,
      proteinPer100g: 26.0,
      carbsPer100g: 0.0,
      fatsPer100g: 2.7,
      fiberPer100g: 0.0,
      availableUnits: [
        _gramUnit,
        PortionUnit(labelAr: 'سمكة متوسطة (200 جم)', gramsPerUnit: 200),
      ],
    ),
    FoodItemEntity(
      id: 'prot_greek_yogurt',
      nameAr: 'زبادي يوناني طبيعي',
      nameEn: 'Greek Yogurt',
      category: FoodCategory.protein,
      caloriesPer100g: 97,
      proteinPer100g: 9.0,
      carbsPer100g: 3.6,
      fatsPer100g: 5.0,
      fiberPer100g: 0.0,
      availableUnits: [
        PortionUnit(labelAr: 'علبة (170 جم)', gramsPerUnit: 170),
        _gramUnit,
        _spoonUnit,
      ],
    ),
    FoodItemEntity(
      id: 'carb_oats',
      nameAr: 'شوفان كامل الحبة',
      nameEn: 'Rolled Oats',
      category: FoodCategory.bakery,
      caloriesPer100g: 389,
      proteinPer100g: 16.9,
      carbsPer100g: 66.3,
      fatsPer100g: 6.9,
      fiberPer100g: 10.6,
      availableUnits: [_gramUnit, _spoonUnit, _cupUnit],
    ),
    FoodItemEntity(
      id: 'dairy_milk',
      nameAr: 'لبن كامل الدسم',
      nameEn: 'Whole Milk',
      category: FoodCategory.protein,
      caloriesPer100g: 61,
      proteinPer100g: 3.2,
      carbsPer100g: 4.8,
      fatsPer100g: 3.3,
      fiberPer100g: 0.0,
      availableUnits: [_cupUnit, _gramUnit, _spoonUnit],
    ),
    FoodItemEntity(
      id: 'carb_white_rice',
      nameAr: 'أرز أبيض مطبوخ',
      nameEn: 'Cooked White Rice',
      category: FoodCategory.egyptian,
      caloriesPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28.2,
      fatsPer100g: 0.3,
      fiberPer100g: 0.4,
      availableUnits: [_gramUnit, _spoonUnit, _cupUnit],
    ),
    FoodItemEntity(
      id: 'carb_basmati_rice',
      nameAr: 'أرز بسمتي مطبوخ',
      nameEn: 'Cooked Basmati Rice',
      category: FoodCategory.egyptian,
      caloriesPer100g: 121,
      proteinPer100g: 3.5,
      carbsPer100g: 25.2,
      fatsPer100g: 0.4,
      fiberPer100g: 0.6,
      availableUnits: [_gramUnit, _spoonUnit, _cupUnit],
    ),
    FoodItemEntity(
      id: 'eg_sweet_potato',
      nameAr: 'بطاطا حلوة مشوية',
      nameEn: 'Roasted Sweet Potato',
      category: FoodCategory.egyptian,
      caloriesPer100g: 90,
      proteinPer100g: 2.0,
      carbsPer100g: 20.7,
      fatsPer100g: 0.1,
      fiberPer100g: 3.3,
      availableUnits: [
        _gramUnit,
        PortionUnit(labelAr: 'ثمرة وسط (150 جم)', gramsPerUnit: 150),
      ],
    ),
    FoodItemEntity(
      id: 'fat_peanut_butter',
      nameAr: 'زبدة فول سوداني طبيعية',
      nameEn: 'Natural Peanut Butter',
      category: FoodCategory.protein,
      caloriesPer100g: 588,
      proteinPer100g: 25.0,
      carbsPer100g: 20.0,
      fatsPer100g: 50.0,
      fiberPer100g: 6.0,
      availableUnits: [_spoonUnit, _gramUnit],
    ),
    FoodItemEntity(
      id: 'fruit_banana',
      nameAr: 'موز طازج',
      nameEn: 'Fresh Banana',
      category: FoodCategory.egyptian,
      caloriesPer100g: 89,
      proteinPer100g: 1.1,
      carbsPer100g: 22.8,
      fatsPer100g: 0.3,
      fiberPer100g: 2.6,
      availableUnits: [
        PortionUnit(labelAr: 'موزة وسط (118 جم)', gramsPerUnit: 118),
        _gramUnit,
      ],
    ),
    FoodItemEntity(
      id: 'fruit_dates',
      nameAr: 'تمر سكري / بلح',
      nameEn: 'Dates',
      category: FoodCategory.egyptian,
      caloriesPer100g: 277,
      proteinPer100g: 1.8,
      carbsPer100g: 75.0,
      fatsPer100g: 0.2,
      fiberPer100g: 6.7,
      availableUnits: [
        PortionUnit(labelAr: 'حبة تمر (10 جم)', gramsPerUnit: 10),
        _gramUnit,
      ],
    ),
  ];

  List<FoodItemEntity> getAllFoods() {
    final customMeals = getCustomMeals();
    return [...customMeals, ...builtInFoods];
  }

  List<FoodItemEntity> getCustomMeals() {
    final raw = _storage.getString(_customMealsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (e) => FoodItemEntity.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomMeal(FoodItemEntity meal) async {
    final current = getCustomMeals().toList();
    current.insert(0, meal);
    await _storage.setString(
      _customMealsKey,
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveCustomMeal(uid, meal);
      } catch (_) {}
    }
  }
}
