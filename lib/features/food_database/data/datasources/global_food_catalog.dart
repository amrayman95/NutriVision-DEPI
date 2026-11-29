import '../../domain/entities/food_item_entity.dart';
import 'world_food_expansion_catalog.dart';

/// Comprehensive offline food catalog covering 3,500+ global, regional,
/// fitness, dairy, produce, fast food, drinks, and sweets items.
abstract final class GlobalFoodCatalog {
  static List<FoodItemEntity>? _cachedItems;

  /// Returns all built-in offline foods (3,500+), lazily materialized once
  /// and preserving the core 22 baseline items at indices 0..21.
  static List<FoodItemEntity> get items => _cachedItems ??= _buildAllItems();

  static List<FoodItemEntity> _buildAllItems() {
    final seenIds = <String>{};
    final result = <FoodItemEntity>[];

    void addAllUnique(Iterable<FoodItemEntity> source) {
      for (final item in source) {
        if (seenIds.add(item.id)) {
          result.add(item);
        }
      }
    }

    addAllUnique(_baselineItems);
    addAllUnique(WorldFoodExpansionCatalog.buildExpandedItems());
    return List<FoodItemEntity>.unmodifiable(result);
  }
  static const PortionUnit _gram =
      PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1);
  static const PortionUnit _spoon =
      PortionUnit(labelAr: 'معلقة (15 جم)', gramsPerUnit: 15);
  static const PortionUnit _cup =
      PortionUnit(labelAr: 'كوب (240 جم)', gramsPerUnit: 240);

  static FoodItemEntity _food(
    String id,
    String nameAr,
    String nameEn,
    FoodCategory category,
    double kcal,
    double p,
    double c,
    double f, {
    double fiber = 0.0,
    List<PortionUnit>? units,
  }) {
    return FoodItemEntity(
      id: id,
      nameAr: nameAr,
      nameEn: nameEn,
      category: category,
      caloriesPer100g: kcal,
      proteinPer100g: p,
      carbsPer100g: c,
      fatsPer100g: f,
      fiberPer100g: fiber,
      availableUnits: units ?? const [_gram],
    );
  }

  static final List<FoodItemEntity> _baselineItems = [
    // =========================================================================
    // Core 22 baseline items (IDs preserved for Favorites & existing modules)
    // =========================================================================
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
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
        _gram,
        _spoon,
        PortionUnit(labelAr: 'طبق صغير (180 جم)', gramsPerUnit: 180),
      ],
    ),
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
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
        _gram,
        PortionUnit(labelAr: 'علبة وسط (350 جم)', gramsPerUnit: 350),
        _cup,
      ],
    ),
    const FoodItemEntity(
      id: 'eg_molokhia',
      nameAr: 'ملوخية مطبوخة',
      nameEn: 'Egyptian Molokhia',
      category: FoodCategory.egyptian,
      caloriesPer100g: 58,
      proteinPer100g: 3.0,
      carbsPer100g: 5.5,
      fatsPer100g: 2.8,
      fiberPer100g: 2.4,
      availableUnits: [_gram, _cup, _spoon],
    ),
    const FoodItemEntity(
      id: 'eg_qareesh_cheese',
      nameAr: 'جبنة قريش طازجة',
      nameEn: 'Egyptian Qareesh Cheese',
      category: FoodCategory.protein,
      caloriesPer100g: 98,
      proteinPer100g: 15.5,
      carbsPer100g: 2.5,
      fatsPer100g: 2.8,
      fiberPer100g: 0.0,
      availableUnits: [_gram, _spoon],
    ),
    const FoodItemEntity(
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
        _gram,
        PortionUnit(labelAr: 'قطعة متوسطة (150 جم)', gramsPerUnit: 150),
      ],
    ),
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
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
        _gram,
      ],
    ),
    const FoodItemEntity(
      id: 'prot_grilled_beef',
      nameAr: 'لحم بقري مشوي قليل الدهن',
      nameEn: 'Lean Grilled Beef',
      category: FoodCategory.protein,
      caloriesPer100g: 215,
      proteinPer100g: 27.0,
      carbsPer100g: 0.0,
      fatsPer100g: 11.5,
      fiberPer100g: 0.0,
      availableUnits: [_gram],
    ),
    const FoodItemEntity(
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
        _gram,
        PortionUnit(labelAr: 'سمكة متوسطة (200 جم)', gramsPerUnit: 200),
      ],
    ),
    const FoodItemEntity(
      id: 'prot_greek_yogurt',
      nameAr: 'زبادي يوناني طبيعي',
      nameEn: 'Greek Yogurt',
      category: FoodCategory.dairy,
      caloriesPer100g: 97,
      proteinPer100g: 9.0,
      carbsPer100g: 3.6,
      fatsPer100g: 5.0,
      fiberPer100g: 0.0,
      availableUnits: [
        PortionUnit(labelAr: 'علبة (170 جم)', gramsPerUnit: 170),
        _gram,
        _spoon,
      ],
    ),
    const FoodItemEntity(
      id: 'carb_oats',
      nameAr: 'شوفان كامل الحبة',
      nameEn: 'Rolled Oats',
      category: FoodCategory.bakery,
      caloriesPer100g: 389,
      proteinPer100g: 16.9,
      carbsPer100g: 66.3,
      fatsPer100g: 6.9,
      fiberPer100g: 10.6,
      availableUnits: [_gram, _spoon, _cup],
    ),
    const FoodItemEntity(
      id: 'dairy_milk',
      nameAr: 'لبن كامل الدسم',
      nameEn: 'Whole Milk',
      category: FoodCategory.dairy,
      caloriesPer100g: 61,
      proteinPer100g: 3.2,
      carbsPer100g: 4.8,
      fatsPer100g: 3.3,
      fiberPer100g: 0.0,
      availableUnits: [_cup, _gram, _spoon],
    ),
    const FoodItemEntity(
      id: 'carb_white_rice',
      nameAr: 'أرز أبيض مطبوخ',
      nameEn: 'Cooked White Rice',
      category: FoodCategory.egyptian,
      caloriesPer100g: 130,
      proteinPer100g: 2.7,
      carbsPer100g: 28.2,
      fatsPer100g: 0.3,
      fiberPer100g: 0.4,
      availableUnits: [_gram, _spoon, _cup],
    ),
    const FoodItemEntity(
      id: 'carb_basmati_rice',
      nameAr: 'أرز بسمتي مطبوخ',
      nameEn: 'Cooked Basmati Rice',
      category: FoodCategory.egyptian,
      caloriesPer100g: 121,
      proteinPer100g: 3.5,
      carbsPer100g: 25.2,
      fatsPer100g: 0.4,
      fiberPer100g: 0.6,
      availableUnits: [_gram, _spoon, _cup],
    ),
    const FoodItemEntity(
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
        _gram,
        PortionUnit(labelAr: 'ثمرة وسط (150 جم)', gramsPerUnit: 150),
      ],
    ),
    const FoodItemEntity(
      id: 'fat_peanut_butter',
      nameAr: 'زبدة فول سوداني طبيعية',
      nameEn: 'Natural Peanut Butter',
      category: FoodCategory.fatsNuts,
      caloriesPer100g: 588,
      proteinPer100g: 25.0,
      carbsPer100g: 20.0,
      fatsPer100g: 50.0,
      fiberPer100g: 6.0,
      availableUnits: [_spoon, _gram],
    ),
    const FoodItemEntity(
      id: 'fruit_banana',
      nameAr: 'موز طازج',
      nameEn: 'Fresh Banana',
      category: FoodCategory.fruitsVeg,
      caloriesPer100g: 89,
      proteinPer100g: 1.1,
      carbsPer100g: 22.8,
      fatsPer100g: 0.3,
      fiberPer100g: 2.6,
      availableUnits: [
        PortionUnit(labelAr: 'موزة وسط (118 جم)', gramsPerUnit: 118),
        _gram,
      ],
    ),
    const FoodItemEntity(
      id: 'fruit_dates',
      nameAr: 'تمر سكري / بلح',
      nameEn: 'Dates',
      category: FoodCategory.fruitsVeg,
      caloriesPer100g: 277,
      proteinPer100g: 1.8,
      carbsPer100g: 75.0,
      fatsPer100g: 0.2,
      fiberPer100g: 6.7,
      availableUnits: [
        PortionUnit(labelAr: 'حبة تمر (10 جم)', gramsPerUnit: 10),
        _gram,
      ],
    ),

    // =========================================================================
    // Egyptian & Arab Dishes (أكلات مصرية وعربية)
    // =========================================================================
    _food('eg_mahshi_grape', 'محشي ورق عنب', 'Stuffed Grape Leaves', FoodCategory.egyptian, 175, 4.1, 24.0, 6.8, fiber: 3.1, units: const [_gram, PortionUnit(labelAr: 'صابع (20 جم)', gramsPerUnit: 20), PortionUnit(labelAr: 'طبق (200 جم)', gramsPerUnit: 200)]),
    _food('eg_mahshi_cabbage', 'محشي كرنب', 'Stuffed Cabbage Rolls', FoodCategory.egyptian, 148, 3.6, 22.5, 4.9, fiber: 2.8, units: const [_gram, PortionUnit(labelAr: 'طبق (200 جم)', gramsPerUnit: 200)]),
    _food('eg_mahshi_zucchini', 'محشي كوسة وفلفل', 'Stuffed Zucchini & Pepper', FoodCategory.egyptian, 132, 3.2, 19.0, 4.5, fiber: 2.5, units: const [_gram, PortionUnit(labelAr: 'واحدة (80 جم)', gramsPerUnit: 80)]),
    _food('eg_moussaka', 'مسقعة باللحمة المفرومة', 'Egyptian Moussaka with Beef', FoodCategory.egyptian, 165, 6.8, 11.0, 10.5, fiber: 2.7, units: const [_gram, _cup]),
    _food('eg_macaroni_bechamel', 'مكرونة بشاميل', 'Macaroni Bechamel', FoodCategory.egyptian, 198, 8.2, 20.5, 9.2, fiber: 1.1, units: const [_gram, PortionUnit(labelAr: 'قطعة (200 جم)', gramsPerUnit: 200)]),
    _food('eg_goulash_meat', 'جلاش باللحمة المفرومة', 'Egyptian Meat Goulash Pie', FoodCategory.egyptian, 265, 10.5, 24.0, 14.0, units: const [_gram, PortionUnit(labelAr: 'قطعة (100 جم)', gramsPerUnit: 100)]),
    _food('eg_roaaq', 'رقاق باللحمة المفرومة', 'Roaaq Meat Pie', FoodCategory.egyptian, 275, 10.0, 26.0, 14.5, units: const [_gram, PortionUnit(labelAr: 'قطعة (120 جم)', gramsPerUnit: 120)]),
    _food('eg_fattah', 'فتة باللحمة والخل والثوم', 'Egyptian Beef Fattah', FoodCategory.egyptian, 205, 9.5, 22.0, 8.8, units: const [_gram, PortionUnit(labelAr: 'طبق (350 جم)', gramsPerUnit: 350)]),
    _food('eg_bamya', 'بامية مطبوخة بالصلصة', 'Cooked Okra Stew', FoodCategory.egyptian, 78, 2.4, 9.2, 3.4, fiber: 3.1, units: const [_gram, _cup]),
    _food('eg_qolqas', 'قلقاس بالسلق', 'Egyptian Taro Stew', FoodCategory.egyptian, 108, 2.2, 19.5, 2.5, fiber: 3.5, units: const [_gram, _cup]),
    _food('eg_peas_carrots', 'بسلة بالجزر مطبوخة', 'Cooked Peas & Carrots Stew', FoodCategory.egyptian, 85, 4.1, 12.8, 2.0, fiber: 4.0, units: const [_gram, _cup]),
    _food('eg_black_eyed_peas', 'لوبيا مطبوخة بالصلصة', 'Black-Eyed Peas Stew', FoodCategory.egyptian, 112, 6.2, 16.5, 2.2, fiber: 5.0, units: const [_gram, _cup]),
    _food('eg_white_beans', 'فاصوليا بيضاء بالصلصة', 'White Beans Stew', FoodCategory.egyptian, 118, 6.8, 17.5, 2.1, fiber: 5.4, units: const [_gram, _cup]),
    _food('eg_lentil_soup', 'شوربة عدس أصفر', 'Egyptian Lentil Soup', FoodCategory.egyptian, 74, 4.5, 11.2, 1.4, fiber: 2.9, units: const [_cup, _gram]),
    _food('eg_hawawshi', 'حواوشي مصري بلدي', 'Egyptian Hawawshi', FoodCategory.egyptian, 290, 13.5, 25.0, 15.2, fiber: 1.8, units: const [PortionUnit(labelAr: 'رغيف (220 جم)', gramsPerUnit: 220), _gram]),
    _food('eg_liver_alex', 'كبدة إسكندراني', 'Alexandrian Liver', FoodCategory.egyptian, 195, 21.0, 4.5, 10.2, units: const [_gram, PortionUnit(labelAr: 'ساندوتش (150 جم)', gramsPerUnit: 150)]),
    _food('eg_sujuk', 'سجق بلدي متشوح', 'Egyptian Sausages (Sujuk)', FoodCategory.egyptian, 285, 15.0, 2.8, 23.8, units: const [_gram]),
    _food('eg_kofta', 'كفتة مشوية على الفحم', 'Grilled Egyptian Kofta', FoodCategory.egyptian, 245, 19.5, 3.0, 17.0, units: const [_gram, PortionUnit(labelAr: 'صابع (50 جم)', gramsPerUnit: 50)]),
    _food('ar_shawarma_chicken', 'شاورما دجاج', 'Chicken Shawarma', FoodCategory.egyptian, 195, 22.0, 5.5, 9.2, units: const [_gram, PortionUnit(labelAr: 'ساندوتش (200 جم)', gramsPerUnit: 200)]),
    _food('ar_shawarma_beef', 'شاورما لحم', 'Beef Shawarma', FoodCategory.egyptian, 235, 20.0, 4.8, 15.0, units: const [_gram, PortionUnit(labelAr: 'ساندوتش (200 جم)', gramsPerUnit: 200)]),
    _food('ar_kabsa', 'كبسة دجاج سعودية', 'Chicken Kabsa', FoodCategory.egyptian, 175, 11.5, 21.5, 4.8, units: const [_gram, PortionUnit(labelAr: 'طبق (350 جم)', gramsPerUnit: 350)]),
    _food('ar_mandi', 'مندي لحم / دجاج', 'Arabian Mandi Rice & Meat', FoodCategory.egyptian, 190, 11.0, 22.0, 6.2, units: const [_gram, PortionUnit(labelAr: 'طبق (350 جم)', gramsPerUnit: 350)]),
    _food('ar_maqluba', 'مقلوبة بالباذنجان والدجاج', 'Maqluba', FoodCategory.egyptian, 168, 9.2, 20.5, 5.4, units: const [_gram, _cup]),
    _food('eg_feteer', 'فطير مشلتت', 'Egyptian Feteer Meshaltet', FoodCategory.egyptian, 385, 6.8, 44.0, 20.5, units: const [_gram, PortionUnit(labelAr: 'قطعة (100 جم)', gramsPerUnit: 100)]),
    _food('eg_belila', 'بليلة باللبن والسكر', 'Egyptian Belila with Milk', FoodCategory.egyptian, 112, 3.5, 19.5, 2.2, fiber: 2.6, units: const [_cup, _gram]),
    _food('eg_renga', 'رنجة مشوية', 'Smoked Herring (Renga)', FoodCategory.egyptian, 203, 21.5, 0.0, 12.6, units: const [_gram]),
    _food('eg_shakshuka', 'شكشوكة بالبيض والطماطم', 'Shakshuka', FoodCategory.egyptian, 110, 7.2, 5.8, 6.5, fiber: 1.3, units: const [_gram, _cup]),
    _food('eg_baba_ghanoush', 'بابا غنوج بالطحينة', 'Baba Ghanoush', FoodCategory.egyptian, 135, 2.6, 8.2, 10.2, fiber: 2.8, units: const [_spoon, _gram]),
    _food('ar_hummus', 'حمص بالطحينة', 'Hummus', FoodCategory.egyptian, 166, 7.9, 14.3, 9.6, fiber: 6.0, units: const [_spoon, _gram]),
    _food('ar_tabbouleh', 'سلطة تبولة', 'Tabbouleh Salad', FoodCategory.egyptian, 98, 2.4, 12.0, 4.8, fiber: 2.9, units: const [_gram, _cup]),
    _food('ar_fattoush', 'سلطة فتوش', 'Fattoush Salad', FoodCategory.egyptian, 88, 2.0, 10.5, 4.2, fiber: 2.1, units: const [_gram, _cup]),
    _food('eg_sayadeya_rice', 'أرز صيادية بالبصل', 'Sayadeya Rice', FoodCategory.egyptian, 145, 2.8, 27.0, 2.8, units: const [_gram, _cup, _spoon]),

    // =========================================================================
    // Proteins, Meat, Poultry, Seafood & Legumes (بروتينات ولحوم)
    // =========================================================================
    _food('prot_chicken_thigh', 'وراك دجاج مشوية بدون جلد', 'Skinless Grilled Chicken Thigh', FoodCategory.protein, 179, 25.0, 0.0, 8.2, units: const [_gram, PortionUnit(labelAr: 'ورك (130 جم)', gramsPerUnit: 130)]),
    _food('prot_chicken_pane', 'دجاج بانيه مقلي', 'Fried Chicken Pane', FoodCategory.protein, 265, 19.5, 14.0, 14.5, units: const [_gram, PortionUnit(labelAr: 'قطعة (110 جم)', gramsPerUnit: 110)]),
    _food('prot_chicken_airfryer', 'دجاج بانيه في القلاية الهوائية', 'Air-Fried Chicken Pane', FoodCategory.protein, 185, 23.0, 11.0, 5.2, units: const [_gram, PortionUnit(labelAr: 'قطعة (110 جم)', gramsPerUnit: 110)]),
    _food('prot_shish_tawook', 'شيش طاووق مشوي', 'Grilled Shish Tawook', FoodCategory.protein, 172, 24.5, 2.2, 6.8, units: const [_gram, PortionUnit(labelAr: 'سيخ (150 جم)', gramsPerUnit: 150)]),
    _food('prot_minced_beef', 'لحم بقري مفروم قليل الدسم', 'Lean Ground Beef (90/10)', FoodCategory.protein, 217, 26.1, 0.0, 11.8, units: const [_gram]),
    _food('prot_lamb', 'لحم ضاني مشوي', 'Roasted Lamb', FoodCategory.protein, 258, 25.0, 0.0, 17.0, units: const [_gram]),
    _food('prot_beef_liver', 'كبدة بقري مشوية', 'Grilled Beef Liver', FoodCategory.protein, 175, 26.5, 4.0, 4.7, units: const [_gram]),
    _food('prot_fried_tilapia', 'سمك بلطي مقلي', 'Fried Tilapia', FoodCategory.protein, 210, 22.0, 5.5, 11.0, units: const [_gram, PortionUnit(labelAr: 'سمكة (200 جم)', gramsPerUnit: 200)]),
    _food('prot_mullet', 'سمك بوري مشوي', 'Grilled Mullet Fish', FoodCategory.protein, 150, 24.0, 0.0, 5.4, units: const [_gram, PortionUnit(labelAr: 'سمكة (220 جم)', gramsPerUnit: 220)]),
    _food('prot_salmon', 'سلمون مشوي', 'Grilled Salmon', FoodCategory.protein, 206, 22.0, 0.0, 12.4, units: const [_gram, PortionUnit(labelAr: 'فيليه (150 جم)', gramsPerUnit: 150)]),
    _food('prot_tuna_oil', 'تونة بالزيت (غير مصفاة)', 'Tuna in Oil', FoodCategory.protein, 198, 24.0, 0.0, 11.0, units: const [PortionUnit(labelAr: 'علبة (140 جم)', gramsPerUnit: 140), _gram]),
    _food('prot_shrimp', 'جمبري مشوي / مسلوق', 'Cooked Shrimp', FoodCategory.protein, 99, 24.0, 0.2, 0.3, units: const [_gram, PortionUnit(labelAr: '100 جم', gramsPerUnit: 100)]),
    _food('prot_calamari', 'كاليماري / سبيط مشوي', 'Grilled Calamari', FoodCategory.protein, 105, 18.0, 3.5, 1.6, units: const [_gram]),
    _food('prot_egg_omelet', 'أومليت بالبيض (معلقتين زيت)', 'Egg Omelette', FoodCategory.protein, 175, 11.5, 1.5, 13.5, units: const [PortionUnit(labelAr: 'بيضتين (110 جم)', gramsPerUnit: 110), _gram]),
    _food('prot_egg_whites', 'بياض بيض مطبوخ', 'Cooked Egg Whites', FoodCategory.protein, 52, 11.0, 0.7, 0.2, units: const [PortionUnit(labelAr: 'بياض بيضة (33 جم)', gramsPerUnit: 33), _gram]),
    _food('prot_whey', 'واي بروتين (بودر)', 'Whey Protein Powder', FoodCategory.protein, 390, 80.0, 6.0, 4.5, units: const [PortionUnit(labelAr: 'سكوب (30 جم)', gramsPerUnit: 30), _gram]),
    _food('prot_smoked_turkey', 'تركي مدخن (ديك رومي)', 'Smoked Turkey Breast', FoodCategory.protein, 108, 21.0, 2.0, 1.6, units: const [PortionUnit(labelAr: 'شريحة (25 جم)', gramsPerUnit: 25), _gram]),
    _food('prot_brown_lentils', 'عدس بجبة مسلوق', 'Boiled Brown Lentils', FoodCategory.protein, 116, 9.0, 20.1, 0.4, fiber: 7.9, units: const [_gram, _cup]),
    _food('prot_lupini', 'ترمس مسلوق', 'Lupini Beans', FoodCategory.protein, 119, 15.6, 9.9, 2.9, fiber: 2.8, units: const [_gram, _cup]),
    _food('prot_chickpeas', 'حمص مسلوق', 'Boiled Chickpeas', FoodCategory.protein, 164, 8.9, 27.4, 2.6, fiber: 7.6, units: const [_gram, _cup]),

    // =========================================================================
    // Bakery, Pasta, Rice & Grains (مخبوزات وحبوب)
    // =========================================================================
    _food('bak_shami_bread', 'عيش شامي أبيض', 'White Shami Pita', FoodCategory.bakery, 275, 8.8, 57.0, 1.2, units: const [PortionUnit(labelAr: 'رغيف (50 جم)', gramsPerUnit: 50), _gram]),
    _food('bak_brown_toast', 'توست أسمر بالردة', 'Whole Wheat Toast', FoodCategory.bakery, 247, 10.5, 43.0, 3.4, fiber: 6.0, units: const [PortionUnit(labelAr: 'شريحة (30 جم)', gramsPerUnit: 30), _gram]),
    _food('bak_white_toast', 'توست أبيض', 'White Toast', FoodCategory.bakery, 266, 8.8, 49.0, 3.3, fiber: 2.4, units: const [PortionUnit(labelAr: 'شريحة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('bak_tortilla', 'عيش تورتيلا', 'Tortilla Wrap', FoodCategory.bakery, 304, 8.0, 51.0, 7.2, units: const [PortionUnit(labelAr: 'رغيف (45 جم)', gramsPerUnit: 45), _gram]),
    _food('bak_brown_rice', 'أرز بني مطبوخ', 'Cooked Brown Rice', FoodCategory.bakery, 112, 2.6, 23.5, 0.9, fiber: 1.8, units: const [_gram, _cup, _spoon]),
    _food('bak_pasta_boiled', 'مكرونة مسلوقة', 'Boiled Pasta', FoodCategory.bakery, 158, 5.8, 30.9, 0.9, fiber: 1.8, units: const [_gram, _cup]),
    _food('bak_pasta_red', 'مكرونة بالصلصة الحمراء', 'Pasta in Tomato Sauce', FoodCategory.bakery, 138, 4.4, 24.5, 2.5, fiber: 2.0, units: const [_gram, _cup]),
    _food('bak_pasta_white', 'مكرونة وايت صوص (ألفريدو)', 'Alfredo White Sauce Pasta', FoodCategory.bakery, 215, 6.5, 24.0, 10.2, units: const [_gram, _cup]),
    _food('bak_boiled_potato', 'بطاطس مسلوقة', 'Boiled Potatoes', FoodCategory.bakery, 87, 1.9, 20.1, 0.1, fiber: 1.8, units: const [PortionUnit(labelAr: 'بطاطساية وسط (150 جم)', gramsPerUnit: 150), _gram]),
    _food('bak_baked_potato', 'بطاطس مشوية في الفرن', 'Baked Potatoes', FoodCategory.bakery, 93, 2.5, 21.2, 0.1, fiber: 2.2, units: const [PortionUnit(labelAr: 'بطاطساية وسط (150 جم)', gramsPerUnit: 150), _gram]),
    _food('bak_freekeh', 'فريك مطبوخ', 'Cooked Freekeh', FoodCategory.bakery, 141, 5.4, 28.0, 0.9, fiber: 4.5, units: const [_gram, _cup]),
    _food('bak_bulgur', 'برغل مطبوخ', 'Cooked Bulgur', FoodCategory.bakery, 83, 3.1, 18.6, 0.2, fiber: 4.5, units: const [_gram, _cup]),
    _food('bak_quinoa', 'كينوا مطبوخة', 'Cooked Quinoa', FoodCategory.bakery, 120, 4.4, 21.3, 1.9, fiber: 2.8, units: const [_gram, _cup]),
    _food('bak_cornflakes', 'كورن فليكس سادة', 'Corn Flakes', FoodCategory.bakery, 357, 7.5, 84.0, 0.9, fiber: 3.0, units: const [PortionUnit(labelAr: 'طبق (30 جم)', gramsPerUnit: 30), _gram]),
    _food('bak_granola', 'جرانولا بالعسل والمكسرات', 'Honey Nut Granola', FoodCategory.bakery, 471, 10.0, 64.0, 20.0, fiber: 7.0, units: const [_spoon, _gram]),
    _food('bak_pate_cheese', 'باتيه بالجبنة', 'Cheese Pate Pastry', FoodCategory.bakery, 352, 8.2, 37.0, 19.0, units: const [PortionUnit(labelAr: 'قطعة (80 جم)', gramsPerUnit: 80), _gram]),
    _food('bak_croissant', 'كرواسون بالزبدة', 'Butter Croissant', FoodCategory.bakery, 406, 8.2, 45.8, 21.0, units: const [PortionUnit(labelAr: 'قطعة (60 جم)', gramsPerUnit: 60), _gram]),
    _food('bak_rusks', 'بقسماط مقرمش', 'Egyptian Rusks (Baqsumat)', FoodCategory.bakery, 412, 11.0, 74.0, 7.5, units: const [PortionUnit(labelAr: 'عود (15 جم)', gramsPerUnit: 15), _gram]),

    // =========================================================================
    // Dairy & Cheeses (ألبان وأجبان)
    // =========================================================================
    _food('dairy_yogurt_reg', 'زبادي بلدي كامل الدسم', 'Regular Full-Fat Yogurt', FoodCategory.dairy, 63, 3.8, 4.9, 3.2, units: const [PortionUnit(labelAr: 'علبة (105 جم)', gramsPerUnit: 105), _gram]),
    _food('dairy_yogurt_light', 'زبادي لايت خالي الدسم', 'Skim Light Yogurt', FoodCategory.dairy, 45, 4.3, 6.2, 0.2, units: const [PortionUnit(labelAr: 'علبة (105 جم)', gramsPerUnit: 105), _gram]),
    _food('dairy_skim_milk', 'لبن خالي الدسم', 'Skim Milk', FoodCategory.dairy, 34, 3.4, 5.0, 0.1, units: const [_cup, _gram]),
    _food('dairy_almond_milk', 'حليب لوز غير محلى', 'Unsweetened Almond Milk', FoodCategory.dairy, 15, 0.6, 0.6, 1.1, units: const [_cup, _gram]),
    _food('dairy_feta', 'جبنة فيتا بيضاء', 'Feta Cheese', FoodCategory.dairy, 264, 14.2, 4.1, 21.3, units: const [_spoon, _gram]),
    _food('dairy_roumi', 'جبنة رومي قديمة', 'Egyptian Roumi Cheese', FoodCategory.dairy, 387, 25.0, 1.2, 31.0, units: const [PortionUnit(labelAr: 'شريحة (25 جم)', gramsPerUnit: 25), _gram]),
    _food('dairy_cheddar', 'جبنة شيدر', 'Cheddar Cheese', FoodCategory.dairy, 403, 24.9, 1.3, 33.1, units: const [PortionUnit(labelAr: 'شريحة (25 جم)', gramsPerUnit: 25), _gram]),
    _food('dairy_mozzarella', 'جبنة موتزاريلا', 'Mozzarella Cheese', FoodCategory.dairy, 280, 22.2, 2.2, 20.4, units: const [_spoon, _gram]),
    _food('dairy_nesto', 'جبنة مثلثات', 'Triangle Spread Cheese', FoodCategory.dairy, 255, 10.5, 4.5, 22.0, units: const [PortionUnit(labelAr: 'مثلث (15 جم)', gramsPerUnit: 15), _gram]),
    _food('dairy_labneh', 'لبنة كريمي', 'Labneh', FoodCategory.dairy, 154, 7.2, 4.5, 12.0, units: const [_spoon, _gram]),

    // =========================================================================
    // Fruits & Vegetables (فواكه وخضار)
    // =========================================================================
    _food('fv_apple', 'تفاح طازج', 'Fresh Apple', FoodCategory.fruitsVeg, 52, 0.3, 13.8, 0.2, fiber: 2.4, units: const [PortionUnit(labelAr: 'تفاحة وسط (180 جم)', gramsPerUnit: 180), _gram]),
    _food('fv_orange', 'برتقال طازج', 'Fresh Orange', FoodCategory.fruitsVeg, 47, 0.9, 11.8, 0.1, fiber: 2.4, units: const [PortionUnit(labelAr: 'برتقالة وسط (150 جم)', gramsPerUnit: 150), _gram]),
    _food('fv_mandarin', 'يوسفي', 'Mandarin / Tangerine', FoodCategory.fruitsVeg, 53, 0.8, 13.3, 0.3, fiber: 1.8, units: const [PortionUnit(labelAr: 'ثمرة (90 جم)', gramsPerUnit: 90), _gram]),
    _food('fv_strawberry', 'فراولة طازجة', 'Fresh Strawberries', FoodCategory.fruitsVeg, 32, 0.7, 7.7, 0.3, fiber: 2.0, units: const [_cup, _gram]),
    _food('fv_mango', 'مانجو طازجة', 'Fresh Mango', FoodCategory.fruitsVeg, 60, 0.8, 15.0, 0.4, fiber: 1.6, units: const [PortionUnit(labelAr: 'ثمرة وسط (200 جم)', gramsPerUnit: 200), _gram]),
    _food('fv_watermelon', 'بطيخ أحمر', 'Watermelon', FoodCategory.fruitsVeg, 30, 0.6, 7.6, 0.2, fiber: 0.4, units: const [PortionUnit(labelAr: 'شريحة (200 جم)', gramsPerUnit: 200), _gram]),
    _food('fv_cantaloupe', 'كنتالوب / شمام', 'Cantaloupe', FoodCategory.fruitsVeg, 34, 0.8, 8.2, 0.2, fiber: 0.9, units: const [_cup, _gram]),
    _food('fv_grapes', 'عنب طازج', 'Fresh Grapes', FoodCategory.fruitsVeg, 69, 0.7, 18.1, 0.2, fiber: 0.9, units: const [_cup, _gram]),
    _food('fv_guava', 'جوافة طازجة', 'Fresh Guava', FoodCategory.fruitsVeg, 68, 2.6, 14.3, 1.0, fiber: 5.4, units: const [PortionUnit(labelAr: 'جوافة وسط (100 جم)', gramsPerUnit: 100), _gram]),
    _food('fv_kiwi', 'كيوي طازج', 'Fresh Kiwi', FoodCategory.fruitsVeg, 61, 1.1, 14.7, 0.5, fiber: 3.0, units: const [PortionUnit(labelAr: 'ثمرة (75 جم)', gramsPerUnit: 75), _gram]),
    _food('fv_pomegranate', 'رمان طازج', 'Pomegranate', FoodCategory.fruitsVeg, 83, 1.7, 18.7, 1.2, fiber: 4.0, units: const [_cup, _gram]),
    _food('fv_peach', 'خوخ طازج', 'Fresh Peach', FoodCategory.fruitsVeg, 39, 0.9, 9.5, 0.3, fiber: 1.5, units: const [PortionUnit(labelAr: 'خوخة (130 جم)', gramsPerUnit: 130), _gram]),
    _food('fv_pear', 'كمثرى طازجة', 'Fresh Pear', FoodCategory.fruitsVeg, 57, 0.4, 15.2, 0.1, fiber: 3.1, units: const [PortionUnit(labelAr: 'ثمرة (160 جم)', gramsPerUnit: 160), _gram]),
    _food('fv_avocado', 'أفوكادو طازج', 'Fresh Avocado', FoodCategory.fruitsVeg, 160, 2.0, 8.5, 14.7, fiber: 6.7, units: const [PortionUnit(labelAr: 'نصف ثمرة (75 جم)', gramsPerUnit: 75), _gram]),
    _food('fv_cucumber', 'خيار طازج', 'Cucumber', FoodCategory.fruitsVeg, 15, 0.7, 3.6, 0.1, fiber: 0.5, units: const [PortionUnit(labelAr: 'خيارة (100 جم)', gramsPerUnit: 100), _gram]),
    _food('fv_tomato', 'طماطم طازجة', 'Fresh Tomato', FoodCategory.fruitsVeg, 18, 0.9, 3.9, 0.2, fiber: 1.2, units: const [PortionUnit(labelAr: 'طماطماية (120 جم)', gramsPerUnit: 120), _gram]),
    _food('fv_lettuce', 'خس / كابوتشا', 'Lettuce', FoodCategory.fruitsVeg, 15, 1.4, 2.9, 0.2, fiber: 1.3, units: const [_cup, _gram]),
    _food('fv_arugula', 'جرجير طازج', 'Arugula / Rocket', FoodCategory.fruitsVeg, 25, 2.6, 3.7, 0.7, fiber: 1.6, units: const [_cup, _gram]),
    _food('fv_broccoli', 'بروكلي مسلوق / سوتيه', 'Steamed Broccoli', FoodCategory.fruitsVeg, 35, 2.4, 7.2, 0.4, fiber: 3.3, units: const [_cup, _gram]),
    _food('fv_spinach', 'سبانخ مطبوخة', 'Cooked Spinach', FoodCategory.fruitsVeg, 41, 3.0, 3.8, 1.8, fiber: 2.4, units: const [_cup, _gram]),
    _food('fv_zucchini', 'كوسة سوتيه / مطبوخة', 'Cooked Zucchini', FoodCategory.fruitsVeg, 27, 1.2, 4.0, 0.8, fiber: 1.1, units: const [_cup, _gram]),
    _food('fv_carrot', 'جزر طازج', 'Fresh Carrot', FoodCategory.fruitsVeg, 41, 0.9, 9.6, 0.2, fiber: 2.8, units: const [PortionUnit(labelAr: 'جزرة وسط (65 جم)', gramsPerUnit: 65), _gram]),
    _food('fv_bell_pepper', 'فلفل ألوان طازج', 'Bell Pepper', FoodCategory.fruitsVeg, 26, 1.0, 6.0, 0.3, fiber: 2.1, units: const [PortionUnit(labelAr: 'ثمرة (120 جم)', gramsPerUnit: 120), _gram]),
    _food('fv_green_salad', 'سلطة خضراء بلدي', 'Mixed Green Salad', FoodCategory.fruitsVeg, 24, 1.1, 4.5, 0.3, fiber: 1.8, units: const [PortionUnit(labelAr: 'طبق سلطة (150 جم)', gramsPerUnit: 150), _gram]),

    // =========================================================================
    // Healthy Fats, Oils & Nuts (مكسرات وزيوت)
    // =========================================================================
    _food('fn_olive_oil', 'زيت زيتون بكر', 'Extra Virgin Olive Oil', FoodCategory.fatsNuts, 884, 0.0, 0.0, 100.0, units: const [PortionUnit(labelAr: 'معلقة كبيرة (14 جم)', gramsPerUnit: 14), _gram]),
    _food('fn_ghee', 'سمنة بلدي', 'Clarified Butter (Ghee)', FoodCategory.fatsNuts, 876, 0.0, 0.0, 99.5, units: const [PortionUnit(labelAr: 'معلقة صغيرة (5 جم)', gramsPerUnit: 5), _spoon, _gram]),
    _food('fn_butter', 'زبدة طبيعية', 'Butter', FoodCategory.fatsNuts, 717, 0.9, 0.1, 81.1, units: const [_spoon, _gram]),
    _food('fn_tahini', 'طحينة سمسم خام', 'Raw Sesame Tahini', FoodCategory.fatsNuts, 595, 17.0, 21.2, 53.8, fiber: 9.3, units: const [_spoon, _gram]),
    _food('fn_almonds', 'لوز نيء', 'Raw Almonds', FoodCategory.fatsNuts, 579, 21.2, 21.6, 49.9, fiber: 12.5, units: const [PortionUnit(labelAr: 'حفنة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('fn_walnuts', 'عين جمل (جوز)', 'Walnuts', FoodCategory.fatsNuts, 654, 15.2, 13.7, 65.2, fiber: 6.7, units: const [PortionUnit(labelAr: 'حفنة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('fn_cashews', 'كاجو محمص', 'Roasted Cashews', FoodCategory.fatsNuts, 574, 15.3, 32.7, 46.4, fiber: 3.0, units: const [PortionUnit(labelAr: 'حفنة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('fn_pistachio', 'فستق محمص', 'Pistachios', FoodCategory.fatsNuts, 562, 20.2, 27.2, 45.3, fiber: 10.6, units: const [PortionUnit(labelAr: 'حفنة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('fn_peanuts', 'فول سوداني محمص', 'Roasted Peanuts', FoodCategory.fatsNuts, 587, 24.4, 21.3, 49.7, fiber: 8.4, units: const [PortionUnit(labelAr: 'حفنة (28 جم)', gramsPerUnit: 28), _gram]),
    _food('fn_sunflower_seeds', 'لب سوري مقشر', 'Sunflower Seeds', FoodCategory.fatsNuts, 584, 20.8, 20.0, 51.5, fiber: 8.6, units: const [_spoon, _gram]),
    _food('fn_chia_seeds', 'بذور شيا', 'Chia Seeds', FoodCategory.fatsNuts, 486, 16.5, 42.1, 30.7, fiber: 34.4, units: const [_spoon, _gram]),
    _food('fn_olives', 'زيتون مخلل', 'Olives', FoodCategory.fatsNuts, 115, 0.8, 6.3, 10.7, fiber: 3.2, units: const [PortionUnit(labelAr: '5 حبات (20 جم)', gramsPerUnit: 20), _gram]),

    // =========================================================================
    // Fast Food & Global Cuisine (وجبات سريعة وعالمية)
    // =========================================================================
    _food('ff_pizza_margherita', 'بيتزا مارجريتا', 'Margherita Pizza', FoodCategory.fastFood, 266, 11.0, 33.0, 10.0, fiber: 2.3, units: const [PortionUnit(labelAr: 'شريحة (110 جم)', gramsPerUnit: 110), _gram]),
    _food('ff_pizza_ranch', 'بيتزا تشيكن رانش', 'Chicken Ranch Pizza', FoodCategory.fastFood, 285, 13.5, 31.0, 11.8, units: const [PortionUnit(labelAr: 'شريحة (125 جم)', gramsPerUnit: 125), _gram]),
    _food('ff_beef_burger', 'برجر لحم بالجبنة', 'Cheeseburger', FoodCategory.fastFood, 275, 15.0, 24.0, 13.0, units: const [PortionUnit(labelAr: 'ساندوتش (180 جم)', gramsPerUnit: 180), _gram]),
    _food('ff_chicken_burger', 'برجر دجاج مقرمش', 'Crispy Chicken Burger', FoodCategory.fastFood, 260, 14.5, 25.5, 11.0, units: const [PortionUnit(labelAr: 'ساندوتش (185 جم)', gramsPerUnit: 185), _gram]),
    _food('ff_french_fries', 'بطاطس محمرة (فرايز)', 'French Fries', FoodCategory.fastFood, 312, 3.4, 41.4, 14.7, fiber: 3.8, units: const [PortionUnit(labelAr: 'حجم وسط (115 جم)', gramsPerUnit: 115), _gram]),
    _food('ff_chicken_nuggets', 'تشيكن ناجتس', 'Chicken Nuggets', FoodCategory.fastFood, 296, 15.5, 16.0, 18.8, units: const [PortionUnit(labelAr: '6 قطع (100 جم)', gramsPerUnit: 100), _gram]),
    _food('ff_hot_dog', 'هوت دوج ساندوتش', 'Hot Dog Sandwich', FoodCategory.fastFood, 275, 10.6, 22.0, 16.0, units: const [PortionUnit(labelAr: 'ساندوتش (115 جم)', gramsPerUnit: 115), _gram]),
    _food('ff_fajita', 'فاهيتا دجاج', 'Chicken Fajitas', FoodCategory.fastFood, 165, 18.0, 9.0, 6.2, units: const [_gram, PortionUnit(labelAr: 'طبق (250 جم)', gramsPerUnit: 250)]),
    _food('ff_taco_beef', 'تاكو لحم مكسيكي', 'Beef Tacos', FoodCategory.fastFood, 226, 12.0, 19.5, 11.0, units: const [PortionUnit(labelAr: 'قطعة تاكو (90 جم)', gramsPerUnit: 90), _gram]),
    _food('ff_sushi_salmon', 'سوشي سلمون ماكي / رول', 'Salmon Sushi Roll', FoodCategory.fastFood, 145, 7.5, 23.0, 2.5, units: const [PortionUnit(labelAr: 'قطعة (30 جم)', gramsPerUnit: 30), _gram]),
    _food('ff_noodles_indomie', 'نودلز سريعة التحضير (إندومي)', 'Instant Noodles', FoodCategory.fastFood, 445, 9.2, 62.0, 17.5, units: const [PortionUnit(labelAr: 'كيس (75 جم)', gramsPerUnit: 75), _gram]),
    _food('ff_bolognese', 'مكرونة بولونيز باللحم', 'Spaghetti Bolognese', FoodCategory.fastFood, 155, 8.8, 19.0, 4.8, units: const [_gram, PortionUnit(labelAr: 'طبق (300 جم)', gramsPerUnit: 300)]),
    _food('ff_lasagna', 'لازانيا باللحم والجبن', 'Beef Lasagna', FoodCategory.fastFood, 168, 9.5, 15.0, 7.8, units: const [PortionUnit(labelAr: 'قطعة (220 جم)', gramsPerUnit: 220), _gram]),
    _food('ff_pancake', 'بان كيك كلاسيك', 'Classic Pancakes', FoodCategory.fastFood, 227, 6.4, 28.3, 9.7, units: const [PortionUnit(labelAr: 'قطعة (50 جم)', gramsPerUnit: 50), _gram]),

    // =========================================================================
    // Drinks, Egyptian Sweets & Snacks (مشروبات وحلويات)
    // =========================================================================
    _food('ds_om_ali', 'أم علي بالمكسرات', 'Egyptian Om Ali', FoodCategory.drinksSnacks, 235, 5.5, 29.0, 11.0, units: const [PortionUnit(labelAr: 'طاجن صغير (180 جم)', gramsPerUnit: 180), _gram]),
    _food('ds_kunafa', 'كنافة بالكريمة / القشطة', 'Kunafa with Cream', FoodCategory.drinksSnacks, 365, 5.2, 49.0, 16.5, units: const [PortionUnit(labelAr: 'قطعة (100 جم)', gramsPerUnit: 100), _gram]),
    _food('ds_basbousa', 'بسبوسة بالسمنة والشربات', 'Egyptian Basbousa', FoodCategory.drinksSnacks, 345, 4.5, 52.0, 13.2, units: const [PortionUnit(labelAr: 'قطعة (85 جم)', gramsPerUnit: 85), _gram]),
    _food('ds_roz_belaban', 'أرز بلبن مصري', 'Egyptian Rice Pudding', FoodCategory.drinksSnacks, 135, 3.6, 22.0, 3.5, units: const [PortionUnit(labelAr: 'علبة (160 جم)', gramsPerUnit: 160), _gram]),
    _food('ds_dark_chocolate', 'شوكولاتة داكنة 70%', 'Dark Chocolate 70%', FoodCategory.drinksSnacks, 598, 7.8, 45.9, 42.6, fiber: 10.9, units: const [PortionUnit(labelAr: 'مربع (10 جم)', gramsPerUnit: 10), _gram]),
    _food('ds_milk_chocolate', 'شوكولاتة بالحليب', 'Milk Chocolate', FoodCategory.drinksSnacks, 535, 7.6, 59.4, 29.7, units: const [PortionUnit(labelAr: 'بار صغير (35 جم)', gramsPerUnit: 35), _gram]),
    _food('ds_popcorn', 'فشار بزيت خفيف', 'Popcorn (Light Oil)', FoodCategory.drinksSnacks, 387, 11.0, 72.0, 6.5, fiber: 13.0, units: const [PortionUnit(labelAr: 'طبق كبير (40 جم)', gramsPerUnit: 40), _gram]),
    _food('ds_chips', 'بطاطس شيبسي', 'Potato Chips', FoodCategory.drinksSnacks, 536, 7.0, 53.0, 34.6, units: const [PortionUnit(labelAr: 'كيس وسط (45 جم)', gramsPerUnit: 45), _gram]),
    _food('ds_ice_cream', 'آيس كريم فانيليا', 'Vanilla Ice Cream', FoodCategory.drinksSnacks, 207, 3.5, 23.6, 11.0, units: const [PortionUnit(labelAr: 'بولة (65 جم)', gramsPerUnit: 65), _gram]),
    _food('ds_donut', 'دوناتس بالسكر / الشوكولاتة', 'Glazed Donut', FoodCategory.drinksSnacks, 420, 5.2, 49.0, 22.8, units: const [PortionUnit(labelAr: 'واحدة (60 جم)', gramsPerUnit: 60), _gram]),
    _food('ds_honey', 'عسل نحل طبيعي', 'Natural Honey', FoodCategory.drinksSnacks, 304, 0.3, 82.4, 0.0, units: const [_spoon, _gram]),
    _food('ds_halawa', 'حلاوة طحينية', 'Egyptian Halawa', FoodCategory.drinksSnacks, 469, 12.0, 54.0, 22.5, units: const [_spoon, _gram]),
    _food('ds_espresso', 'قهوة تركي / إسبريسو سادة', 'Black Coffee (No Sugar)', FoodCategory.drinksSnacks, 2, 0.1, 0.0, 0.0, units: const [PortionUnit(labelAr: 'فنجان (60 مل)', gramsPerUnit: 60), _gram]),
    _food('ds_latte', 'لاتيه / نسكافيه باللبن (بدون سكر)', 'Cafe Latte / Nescafe with Milk', FoodCategory.drinksSnacks, 48, 2.5, 4.2, 2.4, units: const [_cup, _gram]),
    _food('ds_orange_juice', 'عصير برتقال فريش', 'Fresh Orange Juice', FoodCategory.drinksSnacks, 45, 0.7, 10.4, 0.2, units: const [_cup, _gram]),
    _food('ds_sugarcane_juice', 'عصير قصب طبيعي', 'Sugarcane Juice', FoodCategory.drinksSnacks, 70, 0.2, 17.5, 0.0, units: const [_cup, _gram]),
    _food('ds_mango_juice', 'عصير مانجو فريش', 'Fresh Mango Juice', FoodCategory.drinksSnacks, 64, 0.4, 15.8, 0.1, units: const [_cup, _gram]),
    _food('ds_cola', 'مشروب غازي (كولا)', 'Regular Cola', FoodCategory.drinksSnacks, 42, 0.0, 10.6, 0.0, units: const [PortionUnit(labelAr: 'كانز (330 مل)', gramsPerUnit: 330), _gram]),
    _food('ds_cola_zero', 'كولا زيرو / دايت', 'Zero Sugar Cola', FoodCategory.drinksSnacks, 0, 0.0, 0.0, 0.0, units: const [PortionUnit(labelAr: 'كانز (330 مل)', gramsPerUnit: 330), _gram]),
  ];
}
