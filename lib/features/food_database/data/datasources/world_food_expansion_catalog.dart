import '../../domain/entities/food_item_entity.dart';

class _BaseFood {
  const _BaseFood(
    this.id,
    this.nameAr,
    this.nameEn,
    this.protein,
    this.carbs,
    this.fats, {
    this.fiber = 0.0,
    this.unit,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final double protein;
  final double carbs;
  final double fats;
  final double fiber;
  final PortionUnit? unit;
}

class _VariantSpec {
  const _VariantSpec(
    this.id,
    this.suffixAr,
    this.suffixEn, {
    this.pMult = 1.0,
    this.cMult = 1.0,
    this.fMult = 1.0,
    this.fibMult = 1.0,
    this.pAdd = 0.0,
    this.cAdd = 0.0,
    this.fAdd = 0.0,
    this.fibAdd = 0.0,
    this.overrideUnit,
  });

  final String id;
  final String suffixAr;
  final String suffixEn;
  final double pMult;
  final double cMult;
  final double fMult;
  final double fibMult;
  final double pAdd;
  final double cAdd;
  final double fAdd;
  final double fibAdd;
  final PortionUnit? overrideUnit;
}

/// Generates 3,400+ realistic, nutritionally consistent global foods covering
/// world cuisines, meats, seafood, fruits, vegetables, grains, bakery, dairy,
/// nuts, drinks, and snacks.
abstract final class WorldFoodExpansionCatalog {
  static const PortionUnit _gram =
      PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1);
  static const PortionUnit _spoon =
      PortionUnit(labelAr: 'معلقة (15 جم)', gramsPerUnit: 15);
  static const PortionUnit _cup =
      PortionUnit(labelAr: 'كوب (240 جم)', gramsPerUnit: 240);
  static const PortionUnit _plate =
      PortionUnit(labelAr: 'طبق متوسط (250 جم)', gramsPerUnit: 250);
  static const PortionUnit _bowl =
      PortionUnit(labelAr: 'بولة (200 جم)', gramsPerUnit: 200);
  static const PortionUnit _slice =
      PortionUnit(labelAr: 'شريحة (30 جم)', gramsPerUnit: 30);
  static const PortionUnit _piece100 =
      PortionUnit(labelAr: 'قطعة متوسطة (100 جم)', gramsPerUnit: 100);
  static const PortionUnit _sandwich =
      PortionUnit(labelAr: 'ساندوتش (180 جم)', gramsPerUnit: 180);

  static double _round1(double v) => (v * 10).round() / 10.0;

  static FoodItemEntity _standalone(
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
      availableUnits: units ?? const [_plate, _gram],
    );
  }

  static List<FoodItemEntity> _generateMatrix({
    required String prefix,
    required FoodCategory category,
    required List<_BaseFood> bases,
    required List<_VariantSpec> variants,
    required PortionUnit defaultUnit,
  }) {
    final items = <FoodItemEntity>[];
    for (final base in bases) {
      for (final v in variants) {
        var p = (base.protein * v.pMult + v.pAdd).clamp(0.0, 95.0);
        var c = (base.carbs * v.cMult + v.cAdd).clamp(0.0, 98.0);
        var f = (base.fats * v.fMult + v.fAdd).clamp(0.0, 100.0);
        var fib = (base.fiber * v.fibMult + v.fibAdd).clamp(0.0, 45.0);

        final macroSum = p + c + f;
        if (macroSum > 100.0) {
          final scale = 99.5 / macroSum;
          p *= scale;
          c *= scale;
          f *= scale;
        }
        if (fib > c) {
          fib = c * 0.7;
        }

        final kcal = (p * 4.0 + c * 4.0 + f * 9.0).clamp(0.0, 900.0);
        final primaryUnit = v.overrideUnit ?? base.unit ?? defaultUnit;
        final units = primaryUnit == _gram
            ? const [_gram]
            : <PortionUnit>[primaryUnit, _gram];

        items.add(
          FoodItemEntity(
            id: '${prefix}_${base.id}_${v.id}',
            nameAr: '${base.nameAr} ${v.suffixAr}'.trim(),
            nameEn: '${base.nameEn} (${v.suffixEn})'.trim(),
            category: category,
            caloriesPer100g: _round1(kcal),
            proteinPer100g: _round1(p),
            carbsPer100g: _round1(c),
            fatsPer100g: _round1(f),
            fiberPer100g: _round1(fib),
            availableUnits: units,
          ),
        );
      }
    }
    return items;
  }

  /// Builds all expanded international food items synchronously.
  static List<FoodItemEntity> buildExpandedItems() {
    return <FoodItemEntity>[
      ..._worldClassics,
      ..._poultryAndMeats(),
      ..._seafood(),
      ..._eggsAndLegumes(),
      ..._worldFruits(),
      ..._worldVegetables(),
      ..._grainsAndPasta(),
      ..._breadsAndBakery(),
      ..._dairyAndPlantMilks(),
      ..._nutsSeedsAndOils(),
      ..._saladsSoupsAndBowls(),
      ..._sandwichesBurgersPizzas(),
      ..._worldHomeDishes(),
      ..._breakfastAndSmoothies(),
      ..._drinksSweetsAndSnacks(),
    ];
  }

  // ===========================================================================
  // 1. Standalone Global Cuisines (~105 iconic dishes)
  // ===========================================================================
  static final List<FoodItemEntity> _worldClassics = [
    // Italian & Mediterranean
    _standalone('wc_risotto_mushroom', 'ريزوتو إيطالي بالمشروم', 'Mushroom Risotto', FoodCategory.fastFood, 145, 3.8, 20.5, 5.2, fiber: 1.0),
    _standalone('wc_pasta_carbonara', 'مكرونة كاربونارا إيطالية', 'Spaghetti Carbonara', FoodCategory.fastFood, 198, 8.6, 22.0, 8.4, fiber: 1.2),
    _standalone('wc_pasta_alfredo', 'فيتوتشيني ألفريدو بالدجاج', 'Chicken Fettuccine Alfredo', FoodCategory.fastFood, 185, 11.2, 16.5, 8.1, fiber: 1.0),
    _standalone('wc_pasta_pesto', 'مكرونة بيستو بالريحان', 'Basil Pesto Pasta', FoodCategory.fastFood, 210, 6.2, 23.0, 10.4, fiber: 1.8),
    _standalone('wc_gnocchi_tomato', 'نيوكي بالصلصة والريحان', 'Tomato Basil Gnocchi', FoodCategory.fastFood, 152, 4.0, 26.5, 3.2, fiber: 2.0),
    _standalone('wc_pizza_pepperoni', 'بيتزا بيبروني', 'Pepperoni Pizza', FoodCategory.fastFood, 298, 12.6, 31.5, 13.4, fiber: 2.0, units: const [PortionUnit(labelAr: 'شريحة (115 جم)', gramsPerUnit: 115), _gram]),
    _standalone('wc_pizza_quattro', 'بيتزا أربعة أجبان', 'Quattro Formaggi Pizza', FoodCategory.fastFood, 305, 13.8, 29.0, 14.8, fiber: 1.8, units: const [PortionUnit(labelAr: 'شريحة (115 جم)', gramsPerUnit: 115), _gram]),
    _standalone('wc_calzone', 'كالزوني بالجبنة والسبانخ', 'Spinach Ricotta Calzone', FoodCategory.fastFood, 265, 11.0, 28.0, 11.8, fiber: 2.1, units: const [PortionUnit(labelAr: 'قطعة (220 جم)', gramsPerUnit: 220), _gram]),
    _standalone('wc_bruschetta', 'بروسكيتا طماطم بالثوم', 'Tomato Basil Bruschetta', FoodCategory.fastFood, 178, 4.6, 25.0, 6.4, fiber: 2.0, units: const [PortionUnit(labelAr: 'شريحة (55 جم)', gramsPerUnit: 55), _gram]),
    _standalone('wc_minestrone', 'شوربة مينيستروني الإيطالية', 'Minestrone Soup', FoodCategory.fastFood, 62, 2.5, 9.8, 1.4, fiber: 2.2, units: const [_cup, _gram]),
    _standalone('wc_tiramisu', 'تيراميسو إيطالي', 'Classic Tiramisu', FoodCategory.drinksSnacks, 283, 5.2, 24.5, 18.0, fiber: 0.6, units: const [_piece100, _gram]),
    _standalone('wc_panna_cotta', 'بانا كوتا بالفانيليا والتوت', 'Berry Panna Cotta', FoodCategory.drinksSnacks, 224, 3.1, 18.0, 15.5, fiber: 0.5, units: const [_piece100, _gram]),

    // Japanese, Korean, Chinese, Thai & Vietnamese
    _standalone('wc_nigiri_salmon', 'سوشي نيجيري سلمون', 'Salmon Nigiri', FoodCategory.fastFood, 160, 9.2, 23.0, 3.4, fiber: 0.4, units: const [PortionUnit(labelAr: 'قطعتان (70 جم)', gramsPerUnit: 70), _gram]),
    _standalone('wc_nigiri_tuna', 'سوشي نيجيري تونة', 'Tuna Nigiri', FoodCategory.fastFood, 142, 10.5, 22.0, 1.2, fiber: 0.3, units: const [PortionUnit(labelAr: 'قطعتان (70 جم)', gramsPerUnit: 70), _gram]),
    _standalone('wc_california_roll', 'سوشي كاليفورنيا رول', 'California Sushi Roll', FoodCategory.fastFood, 148, 5.4, 22.8, 3.8, fiber: 1.5, units: const [PortionUnit(labelAr: '6 قطع (180 جم)', gramsPerUnit: 180), _gram]),
    _standalone('wc_ramen_chicken', 'رامن ياباني بالدجاج والبيض', 'Chicken Shoyu Ramen', FoodCategory.fastFood, 128, 7.6, 15.2, 4.1, fiber: 1.1, units: const [_plate, _gram]),
    _standalone('wc_udon_beef', 'نودلز أودون باللحم', 'Beef Udon Noodles', FoodCategory.fastFood, 138, 7.2, 18.5, 3.8, fiber: 1.2),
    _standalone('wc_teriyaki_chicken', 'دجاج تيرياكي ياباني', 'Chicken Teriyaki', FoodCategory.protein, 174, 21.5, 11.2, 4.6, fiber: 0.4),
    _standalone('wc_tempura_shrimp', 'جمبري تيمبورا مقرمش', 'Shrimp Tempura', FoodCategory.fastFood, 235, 13.0, 21.0, 10.8, fiber: 0.8),
    _standalone('wc_edamame', 'إدامامي مسلوق بملح البحر', 'Steamed Edamame', FoodCategory.fruitsVeg, 121, 11.9, 8.9, 5.2, fiber: 5.2, units: const [_bowl, _gram]),
    _standalone('wc_miso_soup', 'شوربة ميسو اليابانية', 'Miso Soup', FoodCategory.fastFood, 35, 2.4, 3.8, 1.1, fiber: 0.7, units: const [_cup, _gram]),
    _standalone('wc_pad_thai', 'باد تاي بالجمبري والفول السوداني', 'Shrimp Pad Thai', FoodCategory.fastFood, 172, 8.8, 22.0, 5.5, fiber: 1.5),
    _standalone('wc_tom_yum', 'شوربة توم يوم التايلاندية', 'Tom Yum Shrimp Soup', FoodCategory.fastFood, 46, 5.1, 4.2, 0.9, fiber: 0.6, units: const [_cup, _gram]),
    _standalone('wc_thai_green_curry', 'كاري تايلاندي أخضر بالدجاج', 'Thai Green Chicken Curry', FoodCategory.fastFood, 142, 10.2, 6.8, 8.4, fiber: 1.5),
    _standalone('wc_fried_rice_egg', 'أرز مقلي صيني بالبيض والخضار', 'Egg Fried Rice', FoodCategory.fastFood, 168, 5.1, 25.0, 5.2, fiber: 1.2),
    _standalone('wc_kung_pao_chicken', 'دجاج كونغ باو بالكاجو', 'Kung Pao Chicken', FoodCategory.fastFood, 176, 15.2, 10.8, 8.1, fiber: 1.6),
    _standalone('wc_sweet_sour_chicken', 'دجاج سويت آند ساور', 'Sweet and Sour Chicken', FoodCategory.fastFood, 189, 12.4, 21.0, 6.2, fiber: 0.9),
    _standalone('wc_dumplings_steamed', 'دامبلنج / جوزا مطهوة بالبخار', 'Steamed Pork/Chicken Dumplings', FoodCategory.fastFood, 188, 9.8, 24.5, 5.6, fiber: 1.3, units: const [PortionUnit(labelAr: '5 قطع (150 جم)', gramsPerUnit: 150), _gram]),
    _standalone('wc_bibimbap', 'بيبيمباب كوري باللحم والخضار', 'Korean Beef Bibimbap', FoodCategory.fastFood, 146, 8.9, 18.6, 4.0, fiber: 2.0),
    _standalone('wc_bulgogi', 'لحم بولجوجي كوري مشوي', 'Korean Beef Bulgogi', FoodCategory.protein, 188, 19.5, 9.2, 8.0, fiber: 0.5),
    _standalone('wc_kimchi', 'كيمتشي كوري مخمر', 'Korean Kimchi', FoodCategory.fruitsVeg, 18, 1.3, 2.8, 0.2, fiber: 1.6, units: const [_bowl, _gram]),
    _standalone('wc_pho_beef', 'شوربة فو الفيتنامية باللحم', 'Vietnamese Beef Pho', FoodCategory.fastFood, 78, 6.8, 9.2, 1.5, fiber: 0.5, units: const [_plate, _gram]),
    _standalone('wc_banh_mi', 'ساندوتش بان مي فيتنامي', 'Chicken Banh Mi', FoodCategory.fastFood, 215, 12.2, 26.0, 6.8, fiber: 2.1, units: const [_sandwich, _gram]),
    _standalone('wc_spring_rolls_fresh', 'سبرينج رولز فريش بالجمبري', 'Fresh Shrimp Spring Rolls', FoodCategory.fastFood, 112, 6.8, 17.5, 1.6, fiber: 1.4, units: const [PortionUnit(labelAr: 'قطعتان (120 جم)', gramsPerUnit: 120), _gram]),

    // Mexican & Latin American
    _standalone('wc_burrito_chicken', 'بوريتو دجاج بالفاصوليا والأرز', 'Chicken Bean Burrito', FoodCategory.fastFood, 195, 11.4, 24.5, 5.8, fiber: 3.4, units: const [PortionUnit(labelAr: 'بوريتو (250 جم)', gramsPerUnit: 250), _gram]),
    _standalone('wc_burrito_bowl', 'بوريتو بول صحي باللحم والأفوكادو', 'Steak Burrito Bowl', FoodCategory.fastFood, 152, 11.5, 15.0, 5.2, fiber: 3.1),
    _standalone('wc_quesadilla_cheese', 'كاساديا دجاج بالجبنة', 'Chicken Quesadilla', FoodCategory.fastFood, 254, 14.5, 22.0, 12.0, fiber: 1.5, units: const [PortionUnit(labelAr: 'قطعتان (160 جم)', gramsPerUnit: 160), _gram]),
    _standalone('wc_enchiladas', 'إنتشيلادا دجاج مكسيكية', 'Chicken Enchiladas', FoodCategory.fastFood, 178, 10.6, 17.5, 7.4, fiber: 2.2),
    _standalone('wc_guacamole', 'جواكامولي أفوكادو بالليمون', 'Fresh Guacamole', FoodCategory.fatsNuts, 158, 2.0, 8.5, 14.2, fiber: 6.4, units: const [_spoon, _gram]),
    _standalone('wc_nachos_cheese', 'ناتشوز بالجبنة والهلابينو', 'Cheese Nachos', FoodCategory.fastFood, 315, 8.6, 33.0, 16.5, fiber: 2.8),
    _standalone('wc_ceviche', 'سيفيتشي سمك بالليمون والكزبرة', 'Peruvian Fish Ceviche', FoodCategory.protein, 94, 15.8, 4.8, 1.2, fiber: 0.7),
    _standalone('wc_empanada_beef', 'إمبانادا مخبوزة باللحم', 'Baked Beef Empanada', FoodCategory.fastFood, 268, 10.2, 27.0, 13.2, fiber: 1.5, units: const [PortionUnit(labelAr: 'قطعة (110 جم)', gramsPerUnit: 110), _gram]),
    _standalone('wc_churros', 'تشوروز بالقرفة والشوكولاتة', 'Cinnamon Churros', FoodCategory.drinksSnacks, 378, 4.6, 44.0, 20.4, fiber: 1.5, units: const [PortionUnit(labelAr: '3 أصابع (90 جم)', gramsPerUnit: 90), _gram]),

    // Indian & South Asian
    _standalone('wc_butter_chicken', 'دجاج بالزبدة الهندي (بتر تشيكن)', 'Indian Butter Chicken', FoodCategory.fastFood, 168, 14.2, 6.5, 9.6, fiber: 1.1),
    _standalone('wc_tikka_masala', 'تشيكن تيكا ماسالا', 'Chicken Tikka Masala', FoodCategory.fastFood, 154, 14.8, 7.4, 7.2, fiber: 1.2),
    _standalone('wc_biryani_chicken', 'برياني دجاج بالبهارات', 'Chicken Biryani', FoodCategory.fastFood, 165, 10.8, 19.8, 4.6, fiber: 1.0),
    _standalone('wc_biryani_lamb', 'برياني لحم ضاني بالزعفران', 'Lamb Biryani', FoodCategory.fastFood, 184, 10.4, 20.2, 6.8, fiber: 1.0),
    _standalone('wc_dal_tadka', 'عدس هندي متبل (دال تادكا)', 'Indian Dal Tadka', FoodCategory.egyptian, 118, 7.1, 15.8, 3.1, fiber: 4.5),
    _standalone('wc_palak_paneer', 'سبانخ بالجبن الهندي (بالاك بانير)', 'Palak Paneer', FoodCategory.fastFood, 138, 8.2, 5.6, 9.4, fiber: 2.3),
    _standalone('wc_garlic_naan', 'خبز نان هندي بالثوم', 'Garlic Naan Bread', FoodCategory.bakery, 290, 8.8, 48.0, 6.8, fiber: 2.2, units: const [PortionUnit(labelAr: 'رغيف (90 جم)', gramsPerUnit: 90), _gram]),
    _standalone('wc_samosa_veg', 'سمبوسة هندية بالخضار والبازلاء', 'Vegetable Samosa', FoodCategory.fastFood, 262, 5.4, 31.5, 12.8, fiber: 3.1, units: const [PortionUnit(labelAr: 'قطعتان (100 جم)', gramsPerUnit: 100), _gram]),
    _standalone('wc_tandoori_chicken', 'دجاج تندوري مشوي بالزبادي', 'Tandoori Chicken', FoodCategory.protein, 158, 23.5, 3.2, 5.4, fiber: 0.4),

    // Greek, Turkish, Arab, Levantine, Moroccan & Gulf
    _standalone('wc_greek_moussaka', 'مسقعة يونانية بالبشاميل', 'Greek Moussaka', FoodCategory.fastFood, 164, 7.8, 10.2, 10.4, fiber: 2.1),
    _standalone('wc_chicken_souvlaki', 'سوفلاكي دجاج يوناني مشوي', 'Greek Chicken Souvlaki', FoodCategory.protein, 162, 24.0, 2.5, 6.1, fiber: 0.3),
    _standalone('wc_gyro_wrap', 'جيروس لحم بصلصة تزاتزيكي', 'Beef Gyro Wrap', FoodCategory.fastFood, 224, 12.8, 22.0, 9.4, fiber: 1.6, units: const [_sandwich, _gram]),
    _standalone('wc_greek_salad', 'سلطة يونانية بجبنة الفيتا والزيتون', 'Greek Feta Salad', FoodCategory.fruitsVeg, 102, 4.1, 5.4, 7.2, fiber: 1.8),
    _standalone('wc_iskender_kebab', 'إسكندر كباب تركي بالزبادي', 'Turkish Iskender Kebab', FoodCategory.egyptian, 198, 13.5, 14.5, 9.6, fiber: 1.2),
    _standalone('wc_lahmacun', 'لحم بعجين تركي', 'Turkish Lahmacun', FoodCategory.egyptian, 225, 10.2, 29.0, 7.6, fiber: 1.8, units: const [PortionUnit(labelAr: 'قطعة (140 جم)', gramsPerUnit: 140), _gram]),
    _standalone('wc_baklava_pistachio', 'بقلاوة بالفستق الحلبي', 'Pistachio Baklava', FoodCategory.drinksSnacks, 428, 7.2, 49.0, 22.8, fiber: 2.1, units: const [PortionUnit(labelAr: 'قطعتان (80 جم)', gramsPerUnit: 80), _gram]),
    _standalone('wc_couscous_veg', 'كسكس مغربي بالخضار والحمص', 'Moroccan Vegetable Couscous', FoodCategory.egyptian, 126, 4.2, 22.4, 2.1, fiber: 2.8),
    _standalone('wc_tagine_chicken', 'طاجن دجاج مغربي بالزيتون والليمون', 'Moroccan Chicken Tagine', FoodCategory.egyptian, 148, 14.5, 6.2, 7.1, fiber: 1.4),
    _standalone('wc_shakshuka', 'شكشوكة بيض بالطماطم والفلفل', 'Shakshuka Eggs', FoodCategory.egyptian, 108, 7.2, 5.6, 6.4, fiber: 1.4),
    _standalone('wc_kabsa_chicken', 'كبسة دجاج سعودية', 'Saudi Chicken Kabsa', FoodCategory.egyptian, 162, 11.4, 19.5, 4.2, fiber: 0.9),
    _standalone('wc_mandi_lamb', 'مندي لحم حضرمي', 'Lamb Mandi', FoodCategory.egyptian, 186, 11.2, 19.0, 7.1, fiber: 0.7),
    _standalone('wc_machboos', 'مجبوس دجاج خليجي', 'Gulf Chicken Machboos', FoodCategory.egyptian, 166, 11.6, 19.8, 4.4, fiber: 1.0),
    _standalone('wc_mansaf_jordan', 'منسف أردني بالجميد واللحم', 'Jordanian Mansaf', FoodCategory.egyptian, 192, 11.0, 18.0, 8.4, fiber: 0.6),
    _standalone('wc_maqluba', 'مقلوبة باذنجان بالدجاج والأرز', 'Palestinian Maqluba', FoodCategory.egyptian, 158, 9.8, 18.2, 5.1, fiber: 1.8),
    _standalone('wc_fattoush', 'سلطة فتوش بالخبز المحمص والسماق', 'Lebanese Fattoush Salad', FoodCategory.fruitsVeg, 88, 2.2, 11.0, 4.0, fiber: 2.3),
    _standalone('wc_tabbouleh', 'تبولة بقدونس وبرغل', 'Lebanese Tabbouleh', FoodCategory.fruitsVeg, 115, 2.8, 13.5, 5.8, fiber: 3.1),
    _standalone('wc_kibbeh_baked', 'كبة شامية مشوية بالفرن', 'Baked Lebanese Kibbeh', FoodCategory.egyptian, 212, 12.6, 20.5, 8.8, fiber: 2.4, units: const [_piece100, _gram]),
    _standalone('wc_falafel_wrap', 'ساندوتش فلافل بالطحينة والخضار', 'Falafel Tahini Wrap', FoodCategory.egyptian, 232, 8.4, 30.5, 8.6, fiber: 4.5, units: const [_sandwich, _gram]),
    _standalone('wc_hummus_olive', 'حمص بالطحينة وزيت الزيتون', 'Classic Hummus', FoodCategory.egyptian, 178, 7.8, 14.5, 9.8, fiber: 5.5, units: const [_spoon, _bowl, _gram]),
    _standalone('wc_baba_ghanoush', 'متبل باذنجان مشوي بالطحينة', 'Baba Ghanoush', FoodCategory.egyptian, 135, 3.5, 9.8, 9.2, fiber: 3.4, units: const [_spoon, _bowl, _gram]),

    // American, European, Bowls & Modern Healthy Meals
    _standalone('wc_mac_cheese', 'ماك أند تشيز بالجبن الشيدر', 'Classic Mac and Cheese', FoodCategory.fastFood, 196, 8.1, 20.5, 9.1, fiber: 1.1),
    _standalone('wc_chili_con_carne', 'تشيلي كون كارني باللحم والفاصوليا', 'Beef Chili Con Carne', FoodCategory.fastFood, 134, 10.6, 11.2, 5.2, fiber: 3.6),
    _standalone('wc_fish_and_chips', 'فيش أند شيبس بريطاني', 'British Fish and Chips', FoodCategory.fastFood, 238, 11.2, 22.4, 11.5, fiber: 1.5),
    _standalone('wc_shepherds_pie', 'شيبردز باي باللحم والبطاطس المهروسة', 'Shepherd Pie', FoodCategory.fastFood, 146, 8.8, 13.5, 6.2, fiber: 1.6),
    _standalone('wc_ratatouille', 'راتاتوي خضار فرنسي مشوي', 'French Ratatouille', FoodCategory.fruitsVeg, 62, 1.4, 7.2, 3.1, fiber: 2.5),
    _standalone('wc_quiche_lorraine', 'كيش لورين بالجبنة والسبانخ', 'Spinach Cheese Quiche', FoodCategory.fastFood, 234, 9.8, 16.5, 14.2, fiber: 1.2, units: const [PortionUnit(labelAr: 'شريحة (140 جم)', gramsPerUnit: 140), _gram]),
    _standalone('wc_croque_monsieur', 'كروك مسيو توست بالجبنة المشوية', 'Croque Monsieur', FoodCategory.fastFood, 256, 13.5, 22.0, 12.6, fiber: 1.3, units: const [_sandwich, _gram]),
    _standalone('wc_paella_seafood', 'باييا إسبانية بالمأكولات البحرية', 'Spanish Seafood Paella', FoodCategory.fastFood, 152, 10.8, 18.0, 4.1, fiber: 1.1),
    _standalone('wc_poke_salmon', 'بوكي بول سلمون وأفوكادو وأرز', 'Salmon Poke Bowl', FoodCategory.fastFood, 156, 11.2, 16.5, 5.1, fiber: 2.0),
    _standalone('wc_acai_bowl', 'أساي بول بالموز والتوت والشوفان', 'Acai Berry Bowl', FoodCategory.drinksSnacks, 128, 2.8, 22.4, 3.2, fiber: 4.1),
    _standalone('wc_buddha_bowl', 'بوذا بول نباتي بالكينوا والحمص', 'Quinoa Chickpea Buddha Bowl', FoodCategory.fruitsVeg, 136, 5.8, 18.5, 4.2, fiber: 4.6),
    _standalone('wc_caesar_chicken', 'سلطة سيزر بالدجاج المشوي', 'Grilled Chicken Caesar Salad', FoodCategory.fastFood, 142, 13.8, 5.2, 7.4, fiber: 1.4),
    _standalone('wc_cobb_salad', 'كوب سالاد بالبيض والدجاج والأفوكادو', 'Chicken Avocado Cobb Salad', FoodCategory.fastFood, 148, 12.6, 4.1, 9.0, fiber: 2.2),
  ];

  // ===========================================================================
  // 2. Poultry & Meats (30 cuts x 12 preparations = 360)
  // ===========================================================================
  static List<FoodItemEntity> _poultryAndMeats() {
    const bases = [
      _BaseFood('chk_brst', 'صدور دجاج بدون جلد', 'Chicken Breast', 23.0, 0.0, 1.8),
      _BaseFood('chk_thgh', 'وراك دجاج بدون جلد', 'Chicken Thigh', 19.5, 0.0, 7.2),
      _BaseFood('chk_wing', 'أجنحة دجاج', 'Chicken Wings', 18.2, 0.0, 11.5),
      _BaseFood('chk_drum', 'دبابيس دجاج', 'Chicken Drumsticks', 19.0, 0.0, 6.8),
      _BaseFood('chk_tndr', 'تندر / فيليه دجاج', 'Chicken Tenders', 22.5, 0.0, 2.1),
      _BaseFood('chk_mncd', 'دجاج مفروم قليل الدسم', 'Lean Ground Chicken', 20.5, 0.0, 4.8),
      _BaseFood('chk_lvr', 'كبدة دجاج', 'Chicken Liver', 17.0, 0.9, 4.8),
      _BaseFood('trky_brst', 'صدور ديك رومي', 'Turkey Breast', 24.0, 0.0, 1.2),
      _BaseFood('trky_mncd', 'ديك رومي مفروم 93% صافي', 'Lean Ground Turkey', 21.0, 0.0, 6.5),
      _BaseFood('duck_brst', 'صدور بط بدون جلد', 'Lean Duck Breast', 20.0, 0.0, 6.0),
      _BaseFood('quail', 'سمان كامل', 'Quail Meat', 21.8, 0.0, 4.5),
      _BaseFood('rabbit', 'لحم أرنب صافي', 'Rabbit Meat', 21.5, 0.0, 3.6),
      _BaseFood('bf_tndr', 'فيليه بقري صافي (تندرلوين)', 'Beef Tenderloin', 22.0, 0.0, 6.8),
      _BaseFood('bf_sirl', 'ستيك سيرلوين بقري', 'Beef Sirloin Steak', 21.5, 0.0, 7.5),
      _BaseFood('bf_rib', 'ستيك ريب آي بقري', 'Beef Ribeye Steak', 19.2, 0.0, 16.5),
      _BaseFood('bf_flnk', 'فلانك ستيك بقري', 'Beef Flank Steak', 21.8, 0.0, 6.4),
      _BaseFood('bf_mncd95', 'لحم بقري مفروم 95% صافي', '95% Lean Ground Beef', 21.5, 0.0, 5.0),
      _BaseFood('bf_mncd80', 'لحم بقري مفروم متوسط الدسم', '80% Ground Beef', 17.5, 0.0, 19.0),
      _BaseFood('bf_shnk', 'موزة بقري صافية', 'Beef Shank', 21.0, 0.0, 4.8),
      _BaseFood('bf_lvr', 'كبدة بقري صافية', 'Beef Liver', 20.4, 3.9, 3.6),
      _BaseFood('bf_brskt', 'بريسكيت بقري', 'Beef Brisket', 19.5, 0.0, 14.0),
      _BaseFood('bf_shrt_rib', 'ضلوع بقري (شورت ريبز)', 'Beef Short Ribs', 18.0, 0.0, 18.5),
      _BaseFood('veal_cut', 'اسكالوب بتلو', 'Veal Cutlet', 21.6, 0.0, 3.2),
      _BaseFood('lmb_chop', 'ريش لحم ضاني', 'Lamb Chops', 18.5, 0.0, 17.5),
      _BaseFood('lmb_leg', 'فخذة ضاني منزوع الدهن', 'Lean Leg of Lamb', 20.6, 0.0, 7.8),
      _BaseFood('lmb_shnk', 'موزة ضاني', 'Lamb Shank', 20.0, 0.0, 9.2),
      _BaseFood('lmb_mncd', 'لحم ضاني مفروم', 'Ground Lamb', 17.5, 0.0, 18.2),
      _BaseFood('camel', 'لحم جمل قليل الدهن', 'Lean Camel Meat', 22.0, 0.0, 3.0),
      _BaseFood('goat', 'لحم ماعز طازج', 'Goat Meat', 20.6, 0.0, 2.3),
      _BaseFood('bison', 'لحم بايسون قليل الدهن', 'Lean Bison Steak', 21.8, 0.0, 2.4),
    ];

    const variants = [
      _VariantSpec('raw', 'نيء طازج', 'Raw Fresh'),
      _VariantSpec('grill', 'مشوي بدون دهون', 'Grilled Plain', pMult: 1.24, fMult: 0.92),
      _VariantSpec('boil', 'مسلوق بالبهارات', 'Boiled with Spices', pMult: 1.18, fMult: 0.85),
      _VariantSpec('oven', 'مشوي بالفرن بزيت خفيف', 'Oven Roasted Light Oil', pMult: 1.22, fAdd: 2.8),
      _VariantSpec('airfry', 'في الإير فراير', 'Air Fried', pMult: 1.23, fAdd: 1.0),
      _VariantSpec('steam', 'مطهو على البخار', 'Steamed', pMult: 1.15, fMult: 0.88),
      _VariantSpec('pan', 'سوتيه بزبدة خفيفة', 'Pan Seared Light Butter', pMult: 1.2, fAdd: 4.5),
      _VariantSpec('garlic', 'متبل بالثوم والليمون مشوي', 'Garlic Herb Grilled', pMult: 1.22, cAdd: 1.5, fAdd: 2.2),
      _VariantSpec('bbq', 'بصوص الباربيكيو مشوي', 'BBQ Glazed', pMult: 1.18, cAdd: 7.5, fAdd: 1.8),
      _VariantSpec('teri', 'بصوص التيرياكي', 'Teriyaki Style', pMult: 1.16, cAdd: 8.5, fAdd: 1.5),
      _VariantSpec('curry', 'بصلصة الكاري المتبلة', 'Spiced Curry Style', pMult: 1.08, cAdd: 4.5, fAdd: 4.8),
      _VariantSpec('breaded', 'بانيه مقرمش', 'Breaded Crispy', pMult: 0.92, cAdd: 14.0, fAdd: 8.5),
    ];

    return _generateMatrix(
      prefix: 'mt',
      category: FoodCategory.protein,
      bases: bases,
      variants: variants,
      defaultUnit: _piece100,
    );
  }

  // ===========================================================================
  // 3. Fish & Seafood (25 species x 10 preparations = 250)
  // ===========================================================================
  static List<FoodItemEntity> _seafood() {
    const bases = [
      _BaseFood('slmn_atl', 'سمك سلمون أطلسي', 'Atlantic Salmon', 20.4, 0.0, 12.4),
      _BaseFood('slmn_wild', 'سمك سلمون بري', 'Wild Salmon', 21.5, 0.0, 6.4),
      _BaseFood('tuna_fresh', 'سمك تونة طازج', 'Fresh Tuna Steak', 24.4, 0.0, 1.0),
      _BaseFood('cod', 'سمك قُد أبيض', 'Atlantic Cod', 17.8, 0.0, 0.7),
      _BaseFood('seabass', 'سمك قاروص', 'European Sea Bass', 18.4, 0.0, 2.0),
      _BaseFood('bream', 'سمك دنيس', 'Gilthead Sea Bream', 19.6, 0.0, 3.2),
      _BaseFood('mullet', 'سمك بوري', 'Grey Mullet', 19.4, 0.0, 3.8),
      _BaseFood('tilapia', 'سمك بلطي', 'Tilapia Fillet', 20.1, 0.0, 1.7),
      _BaseFood('mackerel', 'سمك ماكريل', 'Atlantic Mackerel', 18.6, 0.0, 13.9),
      _BaseFood('sardine', 'سمك سردين', 'Fresh Sardines', 20.8, 0.0, 10.5),
      _BaseFood('herring', 'سمك رنجة طازج', 'Fresh Herring', 18.0, 0.0, 9.0),
      _BaseFood('trout', 'سمك سلمون مرقط (تراوت)', 'Rainbow Trout', 20.5, 0.0, 5.4),
      _BaseFood('snapper', 'سمك مرجان (ريد سنابر)', 'Red Snapper', 20.5, 0.0, 1.3),
      _BaseFood('grouper', 'سمك وقار / هامور', 'Grouper Fillet', 19.4, 0.0, 1.0),
      _BaseFood('halibut', 'سمك هاليبوت أبيض', 'Halibut Fillet', 18.6, 0.0, 1.3),
      _BaseFood('anchovy', 'سمك أنشوجة', 'Fresh Anchovies', 20.4, 0.0, 4.8),
      _BaseFood('catfish', 'سمك قرموط فيليه', 'Catfish Fillet', 16.4, 0.0, 2.8),
      _BaseFood('sole', 'سمك موسى (سول)', 'Dover Sole', 18.8, 0.0, 1.2),
      _BaseFood('shrimp_lg', 'جمبري جامبو مقشر', 'Large Shrimp', 20.1, 0.2, 1.1),
      _BaseFood('prawns', 'روبيان تايجر', 'Tiger Prawns', 20.4, 0.3, 1.3),
      _BaseFood('calamari', 'كاليماري / سبيط', 'Squid / Calamari', 15.6, 3.1, 1.4),
      _BaseFood('octopus', 'أخطبوط طازج', 'Octopus', 14.9, 2.2, 1.0),
      _BaseFood('crab', 'لحم كابوريا / سلطعون', 'Crab Meat', 18.1, 0.0, 1.1),
      _BaseFood('lobster', 'استاكوزا / لوبستر', 'Lobster Meat', 19.0, 0.5, 0.9),
      _BaseFood('mussels', 'بلح البحر', 'Blue Mussels', 11.9, 3.7, 2.2),
    ];

    const variants = [
      _VariantSpec('raw', 'نيء / ساشيمي', 'Raw / Sashimi'),
      _VariantSpec('grill', 'مشوي بالليمون والكمون', 'Lemon Herb Grilled', pMult: 1.22, fAdd: 1.6),
      _VariantSpec('oven', 'بالفرن بالخضار', 'Oven Baked', pMult: 1.20, cAdd: 1.5, fAdd: 2.2),
      _VariantSpec('steam', 'مطهو على البخار', 'Steamed', pMult: 1.14),
      _VariantSpec('airfry', 'في الإير فراير', 'Air Fried', pMult: 1.21, fAdd: 1.2),
      _VariantSpec('pan', 'فيليه مقلي خفيف بالزيت', 'Pan Seared', pMult: 1.18, fAdd: 5.0),
      _VariantSpec('crispy', 'مقرمش بالبقسماط', 'Crispy Breaded', pMult: 0.92, cAdd: 15.0, fAdd: 8.5),
      _VariantSpec('garlic_btr', 'بصوص الثوم والزبدة', 'Garlic Butter Style', pMult: 1.16, cAdd: 1.2, fAdd: 7.2),
      _VariantSpec('cajun', 'متبل كاجون حار', 'Cajun Spiced', pMult: 1.20, cAdd: 1.5, fAdd: 2.4),
      _VariantSpec('smoked', 'مدخن', 'Cold/Hot Smoked', pMult: 1.12, fMult: 1.05),
    ];

    return _generateMatrix(
      prefix: 'sf',
      category: FoodCategory.protein,
      bases: bases,
      variants: variants,
      defaultUnit: _piece100,
    );
  }

  // ===========================================================================
  // 4. Eggs, Legumes & Plant Proteins (18 bases x 10 forms = 180)
  // ===========================================================================
  static List<FoodItemEntity> _eggsAndLegumes() {
    const bases = [
      _BaseFood('egg_whl', 'بيض دجاج كامل', 'Whole Chicken Egg', 12.6, 0.7, 9.5, unit: PortionUnit(labelAr: 'بيضة (50 جم)', gramsPerUnit: 50)),
      _BaseFood('egg_wht', 'بياض بيض صافي', 'Egg Whites', 10.9, 0.7, 0.2, unit: PortionUnit(labelAr: 'بياض بيضة (33 جم)', gramsPerUnit: 33)),
      _BaseFood('egg_quail', 'بيض سمان', 'Quail Egg', 13.1, 0.4, 11.1, unit: PortionUnit(labelAr: '3 بيضات (30 جم)', gramsPerUnit: 30)),
      _BaseFood('egg_duck', 'بيض بط', 'Duck Egg', 12.8, 1.4, 13.8, unit: PortionUnit(labelAr: 'بيضة (70 جم)', gramsPerUnit: 70)),
      _BaseFood('tofu', 'توفو صويا متماسك', 'Firm Tofu', 15.7, 2.8, 8.7, fiber: 2.3),
      _BaseFood('tempeh', 'تمبيه مخمر عالي البروتين', 'Tempeh', 19.9, 7.6, 10.8, fiber: 5.5),
      _BaseFood('seitan', 'سيتان بروتين القمح', 'Seitan', 25.0, 4.0, 1.9, fiber: 1.0),
      _BaseFood('lntl_brn', 'عدس بني مطبوخ', 'Cooked Brown Lentils', 9.0, 20.1, 0.4, fiber: 7.9, unit: _bowl),
      _BaseFood('lntl_red', 'عدس أحمر / أصفر مطبوخ', 'Cooked Red Lentils', 8.4, 19.2, 0.5, fiber: 6.8, unit: _bowl),
      _BaseFood('lntl_blk', 'عدس أسود (بيلوجا) مطبوخ', 'Cooked Black Lentils', 9.5, 19.5, 0.5, fiber: 8.1, unit: _bowl),
      _BaseFood('chckp', 'حمص مسلوق', 'Cooked Chickpeas', 8.9, 27.4, 2.6, fiber: 7.6, unit: _bowl),
      _BaseFood('blk_bn', 'فاصوليا سوداء مطبوخة', 'Cooked Black Beans', 8.9, 23.7, 0.5, fiber: 8.7, unit: _bowl),
      _BaseFood('kdny_bn', 'فاصوليا حمراء مطبوخة', 'Cooked Red Kidney Beans', 8.7, 22.8, 0.5, fiber: 6.4, unit: _bowl),
      _BaseFood('wht_bn', 'فاصوليا بيضاء مطبوخة', 'Cooked White Beans', 9.7, 25.1, 0.4, fiber: 6.3, unit: _bowl),
      _BaseFood('pnto_bn', 'فاصوليا بينتو مطبوخة', 'Cooked Pinto Beans', 9.0, 26.2, 0.6, fiber: 9.0, unit: _bowl),
      _BaseFood('fava_bn', 'فول عريض مسلوق', 'Cooked Fava Beans', 7.6, 19.6, 0.4, fiber: 5.4, unit: _bowl),
      _BaseFood('lupini', 'ترمس مسلوق مملح', 'Boiled Lupini Beans', 15.6, 9.9, 2.9, fiber: 4.8, unit: _bowl),
      _BaseFood('soy_chk', 'قطع صويا بروتينية مسلوقة', 'Cooked Soy Chunks (TVP)', 17.5, 10.0, 0.8, fiber: 5.5, unit: _bowl),
    ];

    const variants = [
      _VariantSpec('pln', 'سادة بدون إضافات', 'Plain'),
      _VariantSpec('hrb', 'بالكمون والأعشاب', 'Cumin & Herbs', cAdd: 0.6, fAdd: 0.5),
      _VariantSpec('oliv', 'بزيت الزيتون البكر والليمون', 'Olive Oil & Lemon', fAdd: 4.5, cAdd: 0.4),
      _VariantSpec('spcy', 'بصوص الطماطم الحار', 'Spiced Tomato Style', cAdd: 3.2, fAdd: 1.5),
      _VariantSpec('grlc', 'سوتيه بالثوم', 'Garlic Sauteed', cAdd: 1.2, fAdd: 3.0),
      _VariantSpec('tah', 'مع معلقة طحينة', 'With Tahini', pAdd: 1.5, cAdd: 1.8, fAdd: 5.2),
      _VariantSpec('crisp', 'محمص مقرمش بالفرن', 'Oven Roasted Crispy', pMult: 1.25, cMult: 1.2, fAdd: 3.5),
      _VariantSpec('spnt', 'بالسبانخ والخضار', 'With Spinach & Greens', pAdd: 0.8, cAdd: 1.5, fAdd: 1.0, fibAdd: 1.2),
      _VariantSpec('curry', 'بالكاري وجوز الهند', 'Coconut Curry', cAdd: 3.5, fAdd: 5.0),
      _VariantSpec('sald', 'كسلطة باردة بالخل', 'Cold Vinaigrette Salad', cAdd: 1.8, fAdd: 3.2, fibAdd: 0.8),
    ];

    return _generateMatrix(
      prefix: 'ep',
      category: FoodCategory.protein,
      bases: bases,
      variants: variants,
      defaultUnit: _piece100,
    );
  }

  // ===========================================================================
  // 5. World & Tropical Fruits (45 fruits x 8 forms = 360)
  // ===========================================================================
  static List<FoodItemEntity> _worldFruits() {
    const bases = [
      _BaseFood('appl_red', 'تفاح أحمر', 'Red Apple', 0.3, 13.8, 0.2, fiber: 2.4, unit: PortionUnit(labelAr: 'ثمرة (180 جم)', gramsPerUnit: 180)),
      _BaseFood('appl_grn', 'تفاح أخضر', 'Green Apple', 0.4, 13.6, 0.2, fiber: 2.8, unit: PortionUnit(labelAr: 'ثمرة (170 جم)', gramsPerUnit: 170)),
      _BaseFood('banana', 'موز ناضج', 'Banana', 1.1, 22.8, 0.3, fiber: 2.6, unit: PortionUnit(labelAr: 'ثمرة (118 جم)', gramsPerUnit: 118)),
      _BaseFood('orange', 'برتقال طازج', 'Orange', 0.9, 11.8, 0.1, fiber: 2.4, unit: PortionUnit(labelAr: 'ثمرة (140 جم)', gramsPerUnit: 140)),
      _BaseFood('mandrn', 'يوسفي / ماندرين', 'Mandarin / Tangerine', 0.8, 13.3, 0.3, fiber: 1.8, unit: PortionUnit(labelAr: 'ثمرتان (150 جم)', gramsPerUnit: 150)),
      _BaseFood('grpf', 'جريب فروت وردي', 'Pink Grapefruit', 0.8, 10.7, 0.1, fiber: 1.6, unit: PortionUnit(labelAr: 'نصف ثمرة (125 جم)', gramsPerUnit: 125)),
      _BaseFood('lemon', 'ليمون حامض', 'Lemon', 1.1, 9.3, 0.3, fiber: 2.8, unit: PortionUnit(labelAr: 'ثمرة (60 جم)', gramsPerUnit: 60)),
      _BaseFood('lime', 'ليمون أخضر (لايم)', 'Lime', 0.7, 10.5, 0.2, fiber: 2.8, unit: PortionUnit(labelAr: 'ثمرة (65 جم)', gramsPerUnit: 65)),
      _BaseFood('strwb', 'فراولة طازجة', 'Strawberries', 0.7, 7.7, 0.3, fiber: 2.0, unit: _cup),
      _BaseFood('blubr', 'توت أزرق (بلوبيري)', 'Blueberries', 0.7, 14.5, 0.3, fiber: 2.4, unit: _cup),
      _BaseFood('rspbr', 'توت أحمر (رازبيري)', 'Raspberries', 1.2, 11.9, 0.7, fiber: 6.5, unit: _cup),
      _BaseFood('blkbr', 'توت أسود (بلاك بيري)', 'Blackberries', 1.4, 9.6, 0.5, fiber: 5.3, unit: _cup),
      _BaseFood('crnbr', 'توت بري (كرانبيري)', 'Cranberries', 0.5, 12.0, 0.1, fiber: 3.6, unit: _cup),
      _BaseFood('mlbr', 'توت أبيض / أسود شامي', 'Mulberries', 1.4, 9.8, 0.4, fiber: 1.7, unit: _cup),
      _BaseFood('mango', 'مانجو طازجة', 'Mango', 0.8, 15.0, 0.4, fiber: 1.6, unit: _cup),
      _BaseFood('pinapl', 'أناناس طازج', 'Pineapple', 0.5, 13.1, 0.1, fiber: 1.4, unit: _cup),
      _BaseFood('papaya', 'بابايا استوائية', 'Papaya', 0.5, 10.8, 0.3, fiber: 1.7, unit: _cup),
      _BaseFood('kiwi', 'كيوي أخضر / ذهبي', 'Kiwi Fruit', 1.1, 14.7, 0.5, fiber: 3.0, unit: PortionUnit(labelAr: 'ثمرتان (140 جم)', gramsPerUnit: 140)),
      _BaseFood('guava', 'جوافة طازجة', 'Guava', 2.6, 14.3, 1.0, fiber: 5.4, unit: PortionUnit(labelAr: 'ثمرة (110 جم)', gramsPerUnit: 110)),
      _BaseFood('wtrmln', 'بطيخ أحمر', 'Watermelon', 0.6, 7.6, 0.2, fiber: 0.4, unit: PortionUnit(labelAr: 'شريحة (280 جم)', gramsPerUnit: 280)),
      _BaseFood('cantlp', 'شمام / كنتالوب', 'Cantaloupe Melon', 0.8, 8.2, 0.2, fiber: 0.9, unit: _cup),
      _BaseFood('hnydw', 'بطيخ أصفر (هاني ديو)', 'Honeydew Melon', 0.5, 9.1, 0.1, fiber: 0.8, unit: _cup),
      _BaseFood('grps_rd', 'عنب أحمر', 'Red Grapes', 0.7, 18.1, 0.2, fiber: 0.9, unit: _cup),
      _BaseFood('grps_gr', 'عنب أخضر', 'Green Grapes', 0.7, 17.2, 0.2, fiber: 0.9, unit: _cup),
      _BaseFood('cherry', 'كرز أحمر', 'Sweet Cherries', 1.1, 16.0, 0.2, fiber: 2.1, unit: _cup),
      _BaseFood('peach', 'خوخ طازج', 'Peach', 0.9, 9.5, 0.3, fiber: 1.5, unit: PortionUnit(labelAr: 'ثمرة (150 جم)', gramsPerUnit: 150)),
      _BaseFood('nctrn', 'نكتارين', 'Nectarine', 1.1, 10.6, 0.3, fiber: 1.7, unit: PortionUnit(labelAr: 'ثمرة (140 جم)', gramsPerUnit: 140)),
      _BaseFood('aprcot', 'مشمش طازج', 'Apricot', 1.4, 11.1, 0.4, fiber: 2.0, unit: PortionUnit(labelAr: '3 ثمرات (105 جم)', gramsPerUnit: 105)),
      _BaseFood('plum', 'برقوق أحمر / أسود', 'Plum', 0.7, 11.4, 0.3, fiber: 1.4, unit: PortionUnit(labelAr: 'ثمرتان (130 جم)', gramsPerUnit: 130)),
      _BaseFood('pear', 'كمثرى طازجة', 'Pear', 0.4, 15.2, 0.1, fiber: 3.1, unit: PortionUnit(labelAr: 'ثمرة (175 جم)', gramsPerUnit: 175)),
      _BaseFood('pomgrn', 'رمان طازج', 'Pomegranate Arils', 1.7, 18.7, 1.2, fiber: 4.0, unit: _cup),
      _BaseFood('fig', 'تين طازج', 'Fresh Figs', 0.8, 19.2, 0.3, fiber: 2.9, unit: PortionUnit(labelAr: 'ثمرتان (100 جم)', gramsPerUnit: 100)),
      _BaseFood('prickly', 'تين شوكي', 'Prickly Pear', 0.7, 9.6, 0.5, fiber: 3.6, unit: PortionUnit(labelAr: 'ثمرتان (140 جم)', gramsPerUnit: 140)),
      _BaseFood('dates_md', 'تمر مجدول', 'Medjool Dates', 1.8, 75.0, 0.2, fiber: 6.7, unit: PortionUnit(labelAr: '3 تمرات (72 جم)', gramsPerUnit: 72)),
      _BaseFood('persmn', 'كاكا (برسيمون)', 'Persimmon', 0.6, 18.6, 0.2, fiber: 3.6, unit: PortionUnit(labelAr: 'ثمرة (165 جم)', gramsPerUnit: 165)),
      _BaseFood('drgnfrt', 'فاكهة التنين (دراجون فروت)', 'Dragon Fruit', 1.2, 13.0, 0.4, fiber: 3.0, unit: _cup),
      _BaseFood('psnfrt', 'باشن فروت', 'Passion Fruit', 2.2, 23.4, 0.7, fiber: 10.4, unit: PortionUnit(labelAr: '3 ثمرات (55 جم)', gramsPerUnit: 55)),
      _BaseFood('lychee', 'ليتشي آسيوية', 'Lychee', 0.8, 16.5, 0.4, fiber: 1.3, unit: _cup),
      _BaseFood('jackfrt', 'جاك فروت', 'Jackfruit', 1.7, 23.2, 0.6, fiber: 1.5, unit: _cup),
      _BaseFood('starfrt', 'فاكهة النجمة (كارامبولا)', 'Starfruit', 1.0, 6.7, 0.3, fiber: 2.8, unit: PortionUnit(labelAr: 'ثمرة (90 جم)', gramsPerUnit: 90)),
      _BaseFood('pomelo', 'بوملي', 'Pomelo', 0.8, 9.6, 0.0, fiber: 1.0, unit: _cup),
      _BaseFood('kumqut', 'كمكوات', 'Kumquat', 1.9, 15.9, 0.9, fiber: 6.5, unit: _cup),
      _BaseFood('quince', 'سفرجل', 'Quince', 0.4, 15.3, 0.1, fiber: 1.9, unit: PortionUnit(labelAr: 'ثمرة (140 جم)', gramsPerUnit: 140)),
      _BaseFood('coco_mt', 'جوز هند طازج', 'Fresh Coconut Meat', 3.3, 15.2, 33.5, fiber: 9.0, unit: PortionUnit(labelAr: 'قطعة (45 جم)', gramsPerUnit: 45)),
      _BaseFood('cran_dr', 'زبيب ذهبي / أسود', 'Raisins', 3.1, 79.2, 0.5, fiber: 3.7, unit: _spoon),
    ];

    const variants = [
      _VariantSpec('frsh', 'طازج', 'Fresh Raw'),
      _VariantSpec('chilled', 'مقطع في سلطة فواكه', 'Sliced Fruit Cup', cMult: 0.96),
      _VariantSpec('frzn', 'مجمد بدون سكر', 'Unsweetened Frozen'),
      _VariantSpec('dried', 'مجفف بدون سكر مضاف', 'Unsweetened Dried', pMult: 2.2, cMult: 3.1, fMult: 1.5, fibMult: 2.4, overrideUnit: PortionUnit(labelAr: 'حفنة (30 جم)', gramsPerUnit: 30)),
      _VariantSpec('puree', 'بيوريه طبيعي', 'Natural Puree', cMult: 1.05, fibMult: 0.8),
      _VariantSpec('juice', 'عصير طبيعي 100%', '100% Pure Juice', pMult: 0.5, cMult: 0.88, fMult: 0.2, fibMult: 0.08, overrideUnit: _cup),
      _VariantSpec('smth', 'سموذي مع زبادي قليل الدسم', 'Yogurt Smoothie Blend', pAdd: 2.4, cMult: 0.8, fAdd: 0.8, fibMult: 0.7, overrideUnit: _cup),
      _VariantSpec('cnmn', 'مشوي بالقرفة بدون سكر', 'Cinnamon Baked', pMult: 1.05, cMult: 1.08, fibMult: 1.05),
    ];

    return _generateMatrix(
      prefix: 'fr',
      category: FoodCategory.fruitsVeg,
      bases: bases,
      variants: variants,
      defaultUnit: _cup,
    );
  }

  // ===========================================================================
  // 6. Vegetables & Leafy Greens (50 vegetables x 8 preparations = 400)
  // ===========================================================================
  static List<FoodItemEntity> _worldVegetables() {
    const bases = [
      _BaseFood('tom', 'طماطم حمراء', 'Red Tomato', 0.9, 3.9, 0.2, fiber: 1.2),
      _BaseFood('tom_ch', 'طماطم شيري', 'Cherry Tomatoes', 0.9, 3.9, 0.2, fiber: 1.2),
      _BaseFood('cucm', 'خيار طازج', 'Cucumber', 0.7, 3.6, 0.1, fiber: 0.5),
      _BaseFood('lett_r', 'خس روماني', 'Romaine Lettuce', 1.2, 3.3, 0.3, fiber: 2.1),
      _BaseFood('lett_i', 'خس آيسبيرج', 'Iceberg Lettuce', 0.9, 3.0, 0.1, fiber: 1.2),
      _BaseFood('arug', 'جرجير أخضر', 'Arugula / Rocket', 2.6, 3.7, 0.7, fiber: 1.6),
      _BaseFood('spnch', 'سبانخ خضراء', 'Spinach', 2.9, 3.6, 0.4, fiber: 2.2),
      _BaseFood('kale', 'كرنب الكيل (كيل)', 'Kale', 4.3, 8.8, 0.9, fiber: 3.6),
      _BaseFood('broc', 'بروكلي أخضر', 'Broccoli', 2.8, 6.6, 0.4, fiber: 2.6),
      _BaseFood('caul', 'قرنبيط أبيض', 'Cauliflower', 1.9, 5.0, 0.3, fiber: 2.0),
      _BaseFood('carr', 'جزر برتقالي', 'Carrots', 0.9, 9.6, 0.2, fiber: 2.8),
      _BaseFood('bpep_r', 'فلفل رومي أحمر', 'Red Bell Pepper', 1.0, 6.0, 0.3, fiber: 2.1),
      _BaseFood('bpep_g', 'فلفل رومي أخضر', 'Green Bell Pepper', 0.9, 4.6, 0.2, fiber: 1.7),
      _BaseFood('bpep_y', 'فلفل رومي أصفر', 'Yellow Bell Pepper', 1.0, 6.3, 0.2, fiber: 0.9),
      _BaseFood('jalap', 'فلفل هلابينو حار', 'Jalapeno Pepper', 0.9, 6.5, 0.4, fiber: 2.8),
      _BaseFood('oni_r', 'بصل أحمر', 'Red Onion', 1.1, 9.3, 0.1, fiber: 1.7),
      _BaseFood('oni_g', 'بصل أخضر', 'Green Scallions', 1.8, 7.3, 0.2, fiber: 2.6),
      _BaseFood('garlic', 'ثوم طازج', 'Fresh Garlic', 6.4, 33.1, 0.5, fiber: 2.1, unit: _spoon),
      _BaseFood('zucch', 'كوسة خضراء', 'Zucchini / Courgette', 1.2, 3.1, 0.3, fiber: 1.0),
      _BaseFood('eggpl', 'باذنجان رومي / عروس', 'Eggplant / Aubergine', 1.0, 5.9, 0.2, fiber: 3.0),
      _BaseFood('okra', 'بامية خضراء', 'Okra', 1.9, 7.5, 0.2, fiber: 3.2),
      _BaseFood('grn_bn', 'فاصوليا خضراء', 'Green Beans', 1.8, 7.0, 0.2, fiber: 2.7),
      _BaseFood('grn_pea', 'بسلة خضراء', 'Green Peas', 5.4, 14.5, 0.4, fiber: 5.7),
      _BaseFood('snw_pea', 'بازلاء ثلجية (سنو بيز)', 'Snow Peas', 2.8, 7.6, 0.2, fiber: 2.6),
      _BaseFood('mush_w', 'مشروم أبيض طازج', 'White Button Mushrooms', 3.1, 3.3, 0.3, fiber: 1.0),
      _BaseFood('mush_p', 'مشروم بورتوبيلو', 'Portobello Mushrooms', 2.1, 3.9, 0.4, fiber: 1.3),
      _BaseFood('asprg', 'هليون (أسباراجوس)', 'Asparagus', 2.2, 3.9, 0.1, fiber: 2.1),
      _BaseFood('bruss', 'كرنب بروكسل', 'Brussels Sprouts', 3.4, 9.0, 0.3, fiber: 3.8),
      _BaseFood('cab_w', 'كرنب أبيض / ملفوف', 'White Cabbage', 1.3, 5.8, 0.1, fiber: 2.5),
      _BaseFood('cab_r', 'كرنب أحمر / بنفسجي', 'Red Cabbage', 1.4, 7.4, 0.2, fiber: 2.1),
      _BaseFood('bokch', 'بوك تشوي صيني', 'Bok Choy', 1.5, 2.2, 0.2, fiber: 1.0),
      _BaseFood('celry', 'كرفس أخضر', 'Celery', 0.7, 3.0, 0.2, fiber: 1.6),
      _BaseFood('beets', 'بنجر (شمندر)', 'Beetroot', 1.6, 9.6, 0.2, fiber: 2.8),
      _BaseFood('radsh', 'فجل أحمر', 'Red Radish', 0.7, 3.4, 0.1, fiber: 1.6),
      _BaseFood('turnp', 'لفت أبيض', 'Turnip', 0.9, 6.4, 0.1, fiber: 1.8),
      _BaseFood('pot_w', 'بطاطس بيضاء', 'White Potato', 2.0, 17.5, 0.1, fiber: 2.2),
      _BaseFood('pot_sw', 'بطاطا حلوة', 'Sweet Potato', 1.6, 20.1, 0.1, fiber: 3.0),
      _BaseFood('pumpk', 'قرع عسلي (يقطين)', 'Pumpkin / Butternut', 1.0, 6.5, 0.1, fiber: 0.5),
      _BaseFood('corn', 'ذرة حلوة صفراء', 'Sweet Yellow Corn', 3.3, 18.7, 1.4, fiber: 2.0),
      _BaseFood('artch', 'خرشوف (أرضي شوكي)', 'Artichoke', 3.3, 10.5, 0.2, fiber: 5.4),
      _BaseFood('leek', 'كرات (ليك)', 'Leeks', 1.5, 14.2, 0.3, fiber: 1.8),
      _BaseFood('fenl', 'شمر طازج', 'Fennel Bulb', 1.2, 7.3, 0.2, fiber: 3.1),
      _BaseFood('parsl', 'بقدونس أخضر', 'Fresh Parsley', 3.0, 6.3, 0.8, fiber: 3.3),
      _BaseFood('cilnt', 'كزبرة خضراء', 'Fresh Cilantro', 2.1, 3.7, 0.5, fiber: 2.8),
      _BaseFood('mint', 'نعناع أخضر', 'Fresh Mint Leaves', 3.8, 14.9, 0.9, fiber: 8.0),
      _BaseFood('mlkha', 'ملوخية خضراء', 'Jews Mallow (Molokhia)', 4.5, 5.8, 0.5, fiber: 2.5),
      _BaseFood('trlo', 'قلقاس', 'Taro Root', 1.5, 26.5, 0.2, fiber: 4.1),
      _BaseFood('yams', 'يام / بطاطا استوائية', 'Tropical Yam', 1.5, 27.9, 0.2, fiber: 4.1),
      _BaseFood('snchd', 'سلق أخضر (سويس شارد)', 'Swiss Chard', 1.8, 3.7, 0.2, fiber: 1.6),
      _BaseFood('watercr', 'رشاد / بقلة مائية', 'Watercress', 2.3, 1.3, 0.1, fiber: 0.5),
    ];

    const variants = [
      _VariantSpec('raw', 'طازج / نيء', 'Fresh Raw'),
      _VariantSpec('steam', 'على البخار بدون دهون', 'Steamed Plain', pMult: 1.05, cMult: 1.05),
      _VariantSpec('boil', 'مسلوق ومصفى', 'Boiled', cMult: 0.96),
      _VariantSpec('rost', 'مشوي بالفرن بزيت الزيتون', 'Olive Oil Roasted', pMult: 1.08, cMult: 1.1, fAdd: 4.0),
      _VariantSpec('grill', 'مشوي على الجريل', 'Chargrilled', pMult: 1.1, cMult: 1.12, fAdd: 1.2),
      _VariantSpec('saute', 'سوتيه بالثوم وزيت خفيف', 'Garlic Sauteed', cAdd: 0.8, fAdd: 3.2),
      _VariantSpec('airfry', 'في الإير فراير', 'Air Fried', pMult: 1.12, cMult: 1.14, fAdd: 1.5),
      _VariantSpec('soup', 'بيوريه / شوربة خضار خفيفة', 'Blended Soup Style', pMult: 0.85, cMult: 0.85, fAdd: 0.8),
    ];

    return _generateMatrix(
      prefix: 'vg',
      category: FoodCategory.fruitsVeg,
      bases: bases,
      variants: variants,
      defaultUnit: _cup,
    );
  }

  // ===========================================================================
  // 7. Grains, Rice, Pasta & Cereals (25 bases x 10 styles = 250)
  // ===========================================================================
  static List<FoodItemEntity> _grainsAndPasta() {
    const bases = [
      _BaseFood('rice_wht', 'أرز أبيض طويل الحبة مطبوخ', 'Cooked White Rice', 2.7, 28.2, 0.3, fiber: 0.4),
      _BaseFood('rice_bsm', 'أرز بسمتي أبيض مطبوخ', 'Cooked Basmati Rice', 3.0, 25.0, 0.4, fiber: 0.5),
      _BaseFood('rice_brn', 'أرز بني كامل مطبوخ', 'Cooked Brown Rice', 2.6, 23.0, 0.9, fiber: 1.8),
      _BaseFood('rice_jsm', 'أرز ياسمين مطبوخ', 'Cooked Jasmine Rice', 2.7, 28.0, 0.2, fiber: 0.4),
      _BaseFood('rice_wld', 'أرز بري أسود مطبوخ', 'Cooked Wild Rice', 4.0, 21.3, 0.3, fiber: 1.8),
      _BaseFood('quinoa', 'كينوا بيضاء مطبوخة', 'Cooked White Quinoa', 4.4, 21.3, 1.9, fiber: 2.8),
      _BaseFood('quinoa_r', 'كينوا حمراء ثلاثية الألوان مطبوخة', 'Cooked Tri-Color Quinoa', 4.6, 21.0, 2.0, fiber: 3.0),
      _BaseFood('oats', 'شوفان كامل الحبة جاف', 'Rolled Oats Dry', 13.5, 66.3, 6.9, fiber: 10.1, unit: _bowl),
      _BaseFood('oats_st', 'شوفان مقطع (ستيل كت) جاف', 'Steel Cut Oats Dry', 12.5, 67.5, 6.2, fiber: 10.0, unit: _bowl),
      _BaseFood('buckwh', 'حنطة سوداء مطبوخة', 'Cooked Buckwheat', 3.4, 19.9, 0.6, fiber: 2.7),
      _BaseFood('bulgur', 'برغل قمح مطبوخ', 'Cooked Bulgur Wheat', 3.1, 18.6, 0.2, fiber: 4.5),
      _BaseFood('freek', 'فريك قمح أخضر مطبوخ', 'Cooked Freekeh', 5.0, 24.5, 0.8, fiber: 4.2),
      _BaseFood('barley', 'شعير لؤلؤي مطبوخ', 'Cooked Pearl Barley', 2.3, 28.2, 0.4, fiber: 3.8),
      _BaseFood('cousc', 'كسكس قمح مطبوخ', 'Cooked Couscous', 3.8, 23.2, 0.2, fiber: 1.4),
      _BaseFood('millet', 'دخن (ميليت) مطبوخ', 'Cooked Millet', 3.5, 23.7, 1.0, fiber: 1.3),
      _BaseFood('pasta_w', 'مكرونة سباجيتي مسلوقة', 'Cooked White Pasta', 5.8, 30.9, 0.9, fiber: 1.8),
      _BaseFood('pasta_ww', 'مكرونة قمح كامل مسلوقة', 'Cooked Whole Wheat Pasta', 5.3, 26.5, 0.5, fiber: 4.5),
      _BaseFood('pasta_prot', 'مكرونة بروتين عدس / حمص مسلوقة', 'Cooked Chickpea Protein Pasta', 11.2, 22.0, 1.8, fiber: 5.5),
      _BaseFood('vermic', 'شعرية محمصة مطبوخة', 'Cooked Vermicelli', 5.2, 28.0, 1.2, fiber: 1.5),
      _BaseFood('polent', 'عصيدة ذرة (بولينتا) مطبوخة', 'Cooked Polenta', 1.7, 15.0, 0.5, fiber: 1.2),
      _BaseFood('semol', 'سميد قمح مطبوخ', 'Cooked Semolina Porridge', 3.2, 18.5, 0.4, fiber: 1.0),
      _BaseFood('ndls_r', 'نودلز أرز مطبوخة', 'Cooked Rice Noodles', 1.8, 24.0, 0.2, fiber: 1.0),
      _BaseFood('ndls_s', 'نودلز سوبا (حنطة سوداء) مطبوخة', 'Cooked Soba Noodles', 5.1, 21.4, 0.1, fiber: 1.6),
      _BaseFood('muesli', 'موسلي حبوب وفواكه جاف', 'Unsweetened Muesli', 9.8, 66.0, 5.4, fiber: 8.5, unit: _bowl),
      _BaseFood('cornfl', 'رقائق ذرة (كورن فليكس)', 'Plain Corn Flakes', 7.5, 84.0, 0.9, fiber: 3.0, unit: _bowl),
    ];

    const variants = [
      _VariantSpec('pln', 'سادة مسلوق', 'Plain Boiled'),
      _VariantSpec('stm', 'مطهو بالبخار', 'Steamed', cMult: 0.98),
      _VariantSpec('oliv', 'بمعلقة زيت زيتون', 'With Olive Oil', fAdd: 4.0),
      _VariantSpec('btr', 'بزبدة طبيعية خفيفة', 'Light Buttered', fAdd: 4.5),
      _VariantSpec('tom', 'بصلصة الطماطم والريحان', 'Tomato Basil Sauce', cAdd: 3.5, fAdd: 1.5),
      _VariantSpec('herb', 'بالأعشاب والليمون', 'Lemon Herb', cAdd: 0.8, fAdd: 1.5),
      _VariantSpec('turm', 'بالكركم والبهارات', 'Spiced Turmeric', cAdd: 0.6, fAdd: 1.2),
      _VariantSpec('veg', 'مخلوط بالخضار السوتيه', 'Mixed Vegetables', pAdd: 0.8, cAdd: 2.2, fAdd: 1.8, fibAdd: 1.4),
      _VariantSpec('mush', 'بالمشروم والثوم', 'Garlic Mushroom', pAdd: 1.2, cAdd: 1.5, fAdd: 2.4, fibAdd: 0.8),
      _VariantSpec('chees', 'مع جبنة بارميزان خفيفة', 'Light Parmesan', pAdd: 2.8, fAdd: 3.2),
    ];

    return _generateMatrix(
      prefix: 'gr',
      category: FoodCategory.bakery,
      bases: bases,
      variants: variants,
      defaultUnit: _plate,
    );
  }

  // ===========================================================================
  // 8. Breads & Bakery (25 breads x 8 variants = 200)
  // ===========================================================================
  static List<FoodItemEntity> _breadsAndBakery() {
    const bases = [
      _BaseFood('srdgh', 'خبز ساوردو مخمر طبيعي', 'Sourdough Bread', 9.0, 50.0, 1.4, fiber: 2.8, unit: _slice),
      _BaseFood('whl_wht', 'خبز قمح كامل (توست أسمر)', 'Whole Wheat Bread', 11.0, 44.0, 3.2, fiber: 6.5, unit: _slice),
      _BaseFood('wht_tst', 'توست أبيض', 'White Sandwich Bread', 8.5, 49.0, 3.0, fiber: 2.2, unit: _slice),
      _BaseFood('rye', 'خبز الجاودار (راي)', 'Dark Rye Bread', 8.5, 48.0, 3.3, fiber: 5.8, unit: _slice),
      _BaseFood('multigr', 'خبز متعدد الحبوب', 'Multigrain Bread', 11.5, 43.0, 4.2, fiber: 6.0, unit: _slice),
      _BaseFood('pita_w', 'خبز بيتا أبيض', 'White Pita Bread', 9.1, 55.7, 1.2, fiber: 2.2, unit: PortionUnit(labelAr: 'رغيف (60 جم)', gramsPerUnit: 60)),
      _BaseFood('pita_ww', 'خبز بيتا أسمر كامل الحبة', 'Whole Wheat Pita', 9.8, 55.0, 2.6, fiber: 7.4, unit: PortionUnit(labelAr: 'رغيف (60 جم)', gramsPerUnit: 60)),
      _BaseFood('bagt', 'باجيت فرنسي', 'French Baguette', 9.5, 56.0, 1.5, fiber: 2.4, unit: PortionUnit(labelAr: 'قطعة (70 جم)', gramsPerUnit: 70)),
      _BaseFood('ciab', 'خبز تشياباتا إيطالي', 'Ciabatta Bread', 9.0, 51.0, 3.5, fiber: 2.5, unit: PortionUnit(labelAr: 'قطعة (75 جم)', gramsPerUnit: 75)),
      _BaseFood('focac', 'خبز فوكاشيا بالزيت', 'Focaccia Bread', 7.8, 44.0, 7.8, fiber: 2.2, unit: PortionUnit(labelAr: 'قطعة (80 جم)', gramsPerUnit: 80)),
      _BaseFood('bagel', 'بيجل كلاسيك', 'Plain Bagel', 10.0, 53.0, 1.6, fiber: 2.3, unit: PortionUnit(labelAr: 'حبة (95 جم)', gramsPerUnit: 95)),
      _BaseFood('tort_f', 'تورتيلا دقيق أبيض', 'Flour Tortilla Wrap', 8.2, 50.0, 6.8, fiber: 2.5, unit: PortionUnit(labelAr: 'رغيف (50 جم)', gramsPerUnit: 50)),
      _BaseFood('tort_c', 'تورتيلا ذرة صفراء', 'Corn Tortilla', 5.7, 44.6, 2.8, fiber: 6.3, unit: PortionUnit(labelAr: 'رغيف (30 جم)', gramsPerUnit: 30)),
      _BaseFood('lavash', 'خبز لافاش / صاج رقيق', 'Thin Lavash Flatbread', 9.5, 53.0, 1.8, fiber: 3.0, unit: PortionUnit(labelAr: 'رغيف (65 جم)', gramsPerUnit: 65)),
      _BaseFood('shami', 'خبز شامي أبيض', 'Levant White Pita', 8.8, 56.0, 1.0, fiber: 2.1, unit: PortionUnit(labelAr: 'رغيف (60 جم)', gramsPerUnit: 60)),
      _BaseFood('oat_br', 'خبز شوفان عالي الألياف', 'Oat Bran Bread', 10.5, 42.0, 4.4, fiber: 5.5, unit: _slice),
      _BaseFood('brioche', 'خبز بريوش فرنسي', 'Brioche Bread', 9.0, 47.0, 13.0, fiber: 2.0, unit: _slice),
      _BaseFood('crois', 'كرواسون بالزبدة', 'Butter Croissant', 8.2, 45.8, 21.0, fiber: 2.6, unit: PortionUnit(labelAr: 'قطعة (60 جم)', gramsPerUnit: 60)),
      _BaseFood('eng_muf', 'إنجلش مافن', 'English Muffin', 8.9, 46.0, 1.8, fiber: 2.7, unit: PortionUnit(labelAr: 'حبة (57 جم)', gramsPerUnit: 57)),
      _BaseFood('pretzel', 'بريتزل مخبوز طري', 'Soft Baked Pretzel', 8.8, 58.0, 2.8, fiber: 2.2, unit: _piece100),
      _BaseFood('rice_ck', 'كيك أرز منتفخ (رايس كيك)', 'Puffed Rice Cakes', 8.2, 81.5, 2.8, fiber: 4.2, unit: PortionUnit(labelAr: 'قطعتان (18 جم)', gramsPerUnit: 18)),
      _BaseFood('crispbr', 'خبز مقرمش سويدي (كريسب بريد)', 'Rye Crispbread', 10.2, 68.0, 2.0, fiber: 15.0, unit: PortionUnit(labelAr: 'شريحتان (24 جم)', gramsPerUnit: 24)),
      _BaseFood('breadst', 'بقسماط / جريسيني مقرمش', 'Crisp Breadsticks', 11.0, 70.0, 8.5, fiber: 3.5, unit: PortionUnit(labelAr: '3 أعواد (30 جم)', gramsPerUnit: 30)),
      _BaseFood('glutenf', 'خبز خالي من الجلوتين', 'Gluten-Free Loaf', 4.5, 47.0, 5.5, fiber: 3.8, unit: _slice),
      _BaseFood('kaiser', 'كايزر برجر كلاسيك', 'Burger Bun', 9.2, 51.0, 4.5, fiber: 2.1, unit: PortionUnit(labelAr: 'رغيف (65 جم)', gramsPerUnit: 65)),
    ];

    const variants = [
      _VariantSpec('cls', 'كلاسيك', 'Classic'),
      _VariantSpec('tst', 'محمص بدون إضافات', 'Plain Toasted', pMult: 1.08, cMult: 1.08, fibMult: 1.08),
      _VariantSpec('ses', 'مرشوش بالسمسم', 'Sesame Topped', pAdd: 1.2, fAdd: 2.8),
      _VariantSpec('sd', 'بالحبوب وبذور الشيا والكتان', 'Flax & Chia Seeded', pAdd: 2.0, fAdd: 4.2, fibAdd: 2.5),
      _VariantSpec('grlc', 'بالثوم وزيت الزيتون', 'Garlic Olive Oil', fAdd: 5.5),
      _VariantSpec('ztar', 'بالزعتر وزيت الزيتون', 'Zaatar & Olive Oil', pAdd: 0.8, cAdd: 1.5, fAdd: 6.2, fibAdd: 1.2),
      _VariantSpec('prot', 'مدعم ببروتين عالي', 'High Protein Formula', pAdd: 8.5, cMult: 0.72),
      _VariantSpec('lowc', 'منخفض الكارب (كيتو)', 'Low-Carb / Keto Style', pAdd: 6.5, cMult: 0.25, fAdd: 5.5, fibAdd: 6.0),
    ];

    return _generateMatrix(
      prefix: 'bk',
      category: FoodCategory.bakery,
      bases: bases,
      variants: variants,
      defaultUnit: _slice,
    );
  }

  // ===========================================================================
  // 9. Dairy, Cheeses & Plant Milks (30 items x 7 styles = 210)
  // ===========================================================================
  static List<FoodItemEntity> _dairyAndPlantMilks() {
    const bases = [
      _BaseFood('milk_cw', 'حليب بقري طبيعي', 'Cow Milk', 3.4, 4.8, 3.3, unit: _cup),
      _BaseFood('milk_go', 'حليب ماعز طبيعي', 'Goat Milk', 3.6, 4.5, 4.1, unit: _cup),
      _BaseFood('milk_bf', 'حليب جاموسي طازج', 'Buffalo Milk', 3.8, 5.2, 6.9, unit: _cup),
      _BaseFood('milk_alm', 'حليب لوز غير محلى', 'Unsweetened Almond Milk', 0.6, 0.5, 1.1, unit: _cup),
      _BaseFood('milk_soy', 'حليب صويا طبيعي', 'Soy Milk', 3.3, 1.8, 1.9, unit: _cup),
      _BaseFood('milk_oat', 'حليب شوفان', 'Oat Milk', 1.0, 6.6, 1.5, unit: _cup),
      _BaseFood('milk_coc', 'حليب جوز هند للشرب', 'Coconut Beverage', 0.3, 1.2, 1.8, unit: _cup),
      _BaseFood('kefir', 'مشروب كيفر مخمر', 'Probiotic Kefir', 3.4, 4.5, 2.0, unit: _cup),
      _BaseFood('yog_pl', 'زبادي طبيعي', 'Plain Yogurt', 4.3, 4.7, 3.3, unit: _cup),
      _BaseFood('yog_gk', 'زبادي يوناني صافي', 'Greek Yogurt', 9.5, 3.8, 2.5, unit: _cup),
      _BaseFood('skyr', 'سكير آيسلندي عالي البروتين', 'Icelandic Skyr', 11.0, 4.0, 0.3, unit: _cup),
      _BaseFood('labnh', 'لبنة كريمية', 'Strained Labneh', 6.8, 4.0, 9.5, unit: _spoon),
      _BaseFood('cottg', 'جبنة قريش / كوتيدج', 'Cottage Cheese', 11.5, 3.4, 2.3, unit: _bowl),
      _BaseFood('ricot', 'جبنة ريكوتا', 'Ricotta Cheese', 11.3, 3.0, 12.9, unit: _bowl),
      _BaseFood('mozz', 'جبنة موتزاريلا', 'Mozzarella Cheese', 22.2, 2.2, 22.4, unit: _slice),
      _BaseFood('feta', 'جبنة فيتا', 'Feta Cheese', 14.2, 4.1, 21.3, unit: _slice),
      _BaseFood('hallm', 'جبنة حلوم', 'Halloumi Cheese', 21.2, 2.2, 26.9, unit: _slice),
      _BaseFood('chedd', 'جبنة شيدر', 'Cheddar Cheese', 24.9, 1.3, 33.1, unit: _slice),
      _BaseFood('goud', 'جبنة جودا', 'Gouda Cheese', 24.9, 2.2, 27.4, unit: _slice),
      _BaseFood('edam', 'جبنة إدام هولندية', 'Edam Cheese', 25.0, 1.4, 27.8, unit: _slice),
      _BaseFood('emmnt', 'جبنة إمنتال سويسرية', 'Emmental Swiss Cheese', 28.4, 1.5, 28.0, unit: _slice),
      _BaseFood('parm', 'جبنة بارميزان إيطالية', 'Parmesan Cheese', 35.8, 4.1, 28.6, unit: _spoon),
      _BaseFood('brie', 'جبنة بري فرنسية', 'Brie Cheese', 20.8, 0.5, 27.7, unit: _slice),
      _BaseFood('camem', 'جبنة كاممبير', 'Camembert Cheese', 19.8, 0.5, 24.3, unit: _slice),
      _BaseFood('blchz', 'جبنة ريكفورد / بلو تشيز', 'Blue Cheese', 21.4, 2.3, 28.7, unit: _slice),
      _BaseFood('creamc', 'جبنة كريمي قابلة للدهن', 'Cream Cheese', 6.2, 4.1, 34.2, unit: _spoon),
      _BaseFood('mascp', 'جبنة ماسكربوني', 'Mascarpone Cheese', 4.8, 3.6, 42.0, unit: _spoon),
      _BaseFood('manch', 'جبنة مانشيجو إسبانية', 'Manchego Cheese', 25.5, 0.5, 32.0, unit: _slice),
      _BaseFood('akkaw', 'جبنة عكاوي', 'Akkawi Cheese', 17.5, 2.0, 21.0, unit: _slice),
      _BaseFood('karish', 'جبنة قريش بيضاء لايت', 'Light Karish White Cheese', 15.0, 2.5, 1.5, unit: _slice),
    ];

    const variants = [
      _VariantSpec('whl', 'كامل الدسم', 'Full Fat'),
      _VariantSpec('hf', 'نصف دسم', 'Half Fat / 2%', pMult: 1.04, fMult: 0.55),
      _VariantSpec('lf', 'خالي الدسم / لايت', 'Fat-Free / Light', pMult: 1.08, fMult: 0.15),
      _VariantSpec('hrb', 'بالأعشاب والثوم / حبة البركة', 'Herbs & Spices', cAdd: 0.8, fMult: 0.95),
      _VariantSpec('smkd', 'مدخن', 'Smoked', pMult: 1.02),
      _VariantSpec('org', 'عضوي طبيعي', 'Organic'),
      _VariantSpec('unsl', 'قليل الملح / بدون سكر مضاف', 'Low Sodium / No Added Sugar', fMult: 0.92),
    ];

    return _generateMatrix(
      prefix: 'dy',
      category: FoodCategory.dairy,
      bases: bases,
      variants: variants,
      defaultUnit: _slice,
    );
  }

  // ===========================================================================
  // 10. Nuts, Seeds, Oils & Spreads (25 items x 6 forms = 150)
  // ===========================================================================
  static List<FoodItemEntity> _nutsSeedsAndOils() {
    const bases = [
      _BaseFood('almnd', 'لوز', 'Almonds', 21.2, 21.6, 49.9, fiber: 12.5),
      _BaseFood('walnt', 'عين جمل (جوز)', 'Walnuts', 15.2, 13.7, 65.2, fiber: 6.7),
      _BaseFood('cashew', 'كاجو', 'Cashews', 18.2, 30.2, 43.8, fiber: 3.3),
      _BaseFood('pistc', 'فستق حلبي', 'Pistachios', 20.2, 27.2, 45.3, fiber: 10.6),
      _BaseFood('hazln', 'بندق', 'Hazelnuts', 15.0, 16.7, 60.8, fiber: 9.7),
      _BaseFood('pecan', 'جوز البيكان', 'Pecans', 9.2, 13.9, 72.0, fiber: 9.6),
      _BaseFood('macad', 'مكاديميا', 'Macadamia Nuts', 7.9, 13.8, 75.8, fiber: 8.6),
      _BaseFood('brazl', 'جوز برازيلي', 'Brazil Nuts', 14.3, 12.3, 66.4, fiber: 7.5),
      _BaseFood('pnut', 'فول سوداني', 'Peanuts', 25.8, 16.1, 49.2, fiber: 8.5),
      _BaseFood('pine', 'صنوبر', 'Pine Nuts', 13.7, 13.1, 68.4, fiber: 3.7),
      _BaseFood('chia', 'بذور الشيا', 'Chia Seeds', 16.5, 42.1, 30.7, fiber: 34.4),
      _BaseFood('flax', 'بذور الكتان', 'Flaxseeds', 18.3, 28.9, 42.2, fiber: 27.3),
      _BaseFood('sunfl', 'لب سوري (بذور دوار الشمس)', 'Sunflower Seeds', 20.8, 20.0, 51.5, fiber: 8.6),
      _BaseFood('pumpk_s', 'لب أبيض (بذور اليقطين)', 'Pumpkin Seeds', 30.2, 10.7, 49.0, fiber: 6.0),
      _BaseFood('sesam', 'سمسم', 'Sesame Seeds', 17.7, 23.4, 49.7, fiber: 11.8),
      _BaseFood('hemp', 'بذور القنب (هيمب)', 'Hemp Seeds', 31.6, 8.7, 48.8, fiber: 4.0),
      _BaseFood('avoc_f', 'أفوكادو هاس', 'Hass Avocado', 2.0, 8.5, 14.7, fiber: 6.7, unit: PortionUnit(labelAr: 'نصف حبة (75 جم)', gramsPerUnit: 75)),
      _BaseFood('oliv_oil', 'زيت زيتون', 'Olive Oil', 0.0, 0.0, 100.0),
      _BaseFood('avoc_oil', 'زيت أفوكادو', 'Avocado Oil', 0.0, 0.0, 100.0),
      _BaseFood('coco_oil', 'زيت جوز هند', 'Coconut Oil', 0.0, 0.0, 100.0),
      _BaseFood('ghee', 'سمنة طبيعية صافية (جي)', 'Pure Clarified Ghee', 0.0, 0.0, 99.5),
      _BaseFood('butter', 'زبدة طبيعية غير مملحة', 'Unsalted Natural Butter', 0.9, 0.1, 81.1),
      _BaseFood('tahin', 'طحينة سمسم', 'Sesame Tahini', 17.0, 21.2, 53.8, fiber: 9.3),
      _BaseFood('pnut_bt', 'زبدة فول سوداني طبيعية', 'Natural Peanut Butter', 25.0, 20.0, 50.0, fiber: 6.0),
      _BaseFood('alm_bt', 'زبدة لوز طبيعية', 'Natural Almond Butter', 21.0, 18.8, 55.5, fiber: 10.3),
    ];

    const variants = [
      _VariantSpec('raw', 'نيء / بكر طبيعي', 'Raw / Virgin'),
      _VariantSpec('rst', 'محمص بدون ملح', 'Dry Roasted Unsalted', pMult: 1.02, fMult: 1.02),
      _VariantSpec('slt', 'محمص مملح خفيف', 'Lightly Salted', pMult: 1.01, fMult: 1.02),
      _VariantSpec('crnch', 'مقرمش / مجروش', 'Crunchy / Crushed', cMult: 1.03),
      _VariantSpec('org', 'عضوي معصور على البارد', 'Organic Cold-Pressed'),
      _VariantSpec('hny', 'بالعسل الخفيف', 'Light Honey Glazed', pMult: 0.94, cAdd: 9.0, fMult: 0.92),
    ];

    return _generateMatrix(
      prefix: 'fn',
      category: FoodCategory.fatsNuts,
      bases: bases,
      variants: variants,
      defaultUnit: _spoon,
    );
  }

  // ===========================================================================
  // 11. Salads, Soups & Healthy Bowls (25 dishes x 8 variants = 200)
  // ===========================================================================
  static List<FoodItemEntity> _saladsSoupsAndBowls() {
    const bases = [
      _BaseFood('sld_gard', 'سلطة خضراء مشكلة', 'Mixed Garden Salad', 1.6, 5.2, 0.4, fiber: 2.2),
      _BaseFood('sld_quinoa', 'سلطة كينوا بالأفوكادو والطماطم', 'Quinoa Avocado Salad', 4.2, 15.8, 5.6, fiber: 3.4),
      _BaseFood('sld_med', 'سلطة متوسطية بالحمص والخيار', 'Mediterranean Chickpea Salad', 4.8, 14.5, 4.8, fiber: 4.1),
      _BaseFood('sld_tuna', 'سلطة تونة بالذرة والفلفل', 'Tuna Sweetcorn Salad', 11.8, 6.4, 3.8, fiber: 1.5),
      _BaseFood('sld_nicos', 'سلطة نيسواز الفرنسية', 'French Nicoise Salad', 8.8, 6.2, 6.5, fiber: 1.8),
      _BaseFood('sld_caprs', 'سلطة كابريزي بالموتزاريلا والطماطم', 'Caprese Mozzarella Salad', 8.5, 3.4, 9.2, fiber: 0.9),
      _BaseFood('sld_waldf', 'سلطة والدورف بالتفاح والجوز', 'Apple Walnut Waldorf Salad', 2.6, 12.2, 7.8, fiber: 2.1),
      _BaseFood('sld_cols', 'كول سلو خفيف بالزبادي', 'Light Yogurt Coleslaw', 2.2, 8.8, 3.2, fiber: 2.0),
      _BaseFood('sld_beets', 'سلطة بنجر بجبنة الماعز والجرجير', 'Beetroot Arugula Goat Cheese Salad', 4.1, 8.6, 5.4, fiber: 2.2),
      _BaseFood('sp_lentil', 'شوربة عدس دافئة', 'Warm Lentil Soup', 5.4, 13.8, 1.4, fiber: 4.2),
      _BaseFood('sp_tom', 'شوربة طماطم بالريحان', 'Tomato Basil Soup', 1.6, 7.8, 1.8, fiber: 1.5),
      _BaseFood('sp_mush', 'شوربة مشروم', 'Mushroom Soup', 2.1, 5.2, 3.4, fiber: 0.9),
      _BaseFood('sp_chk_n', 'شوربة دجاج بالشعرية والخضار', 'Chicken Noodle Soup', 4.8, 6.5, 1.8, fiber: 0.8),
      _BaseFood('sp_broc', 'شوربة بروكلي مغذية', 'Broccoli Cream Soup', 3.4, 6.1, 3.8, fiber: 1.8),
      _BaseFood('sp_pumpk', 'شوربة قرع عسلي بالزنجبيل', 'Ginger Pumpkin Soup', 1.4, 8.2, 2.0, fiber: 1.6),
      _BaseFood('sp_onion', 'شوربة بصل فرنسية', 'French Onion Soup', 2.6, 6.8, 2.8, fiber: 0.9),
      _BaseFood('sp_vegb', 'شوربة خضار صافية', 'Clear Vegetable Soup', 1.2, 5.1, 0.5, fiber: 1.4),
      _BaseFood('sp_seaf', 'شوربة سي فود بالجمبري والسمك', 'Seafood Chowder Soup', 7.8, 5.4, 3.8, fiber: 0.4),
      _BaseFood('bwl_teriy', 'تيرياكي بول بالأرز البني', 'Teriyaki Brown Rice Bowl', 9.2, 19.5, 3.6, fiber: 2.0),
      _BaseFood('bwl_fajt', 'فاهيتا بول بالأرز والفاصوليا', 'Fajita Rice & Bean Bowl', 9.8, 17.5, 4.2, fiber: 3.1),
      _BaseFood('bwl_med', 'ميديتيرينيان بول بالخضار والحمص', 'Mediterranean Hummus Bowl', 7.2, 16.4, 5.8, fiber: 3.8),
      _BaseFood('bwl_salmon', 'سلمون بول بالأفوكادو والإدامامي', 'Salmon Edamame Bowl', 11.4, 14.5, 6.2, fiber: 2.5),
      _BaseFood('bwl_shrmp', 'جمبري بول بالكينوا والذرة', 'Shrimp Quinoa Corn Bowl', 10.6, 15.8, 3.4, fiber: 2.4),
      _BaseFood('bwl_tofu', 'توفو بول بالسمسم والبروكلي', 'Sesame Tofu Broccoli Bowl', 8.4, 14.2, 5.2, fiber: 3.0),
      _BaseFood('bwl_steak', 'ستيك بول بالبطاطا الحلوة', 'Steak Sweet Potato Bowl', 11.8, 13.8, 4.8, fiber: 2.2),
    ];

    const variants = [
      _VariantSpec('cls', 'تحضير كلاسيك', 'Classic Style'),
      _VariantSpec('lgt', 'لايت بدون صوصات دسمة', 'Light No Dressing', fMult: 0.6),
      _VariantSpec('xprot', 'بإضافة دجاج مشوي / بروتين عالي', 'Extra Grilled Protein', pAdd: 7.5, fAdd: 1.2),
      _VariantSpec('avoc', 'بإضافة شرائح أفوكادو', 'With Avocado Slices', pAdd: 0.4, cAdd: 1.5, fAdd: 4.5, fibAdd: 1.8),
      _VariantSpec('feta', 'بإضافة جبنة فيتا', 'With Feta Cheese', pAdd: 2.6, fAdd: 3.5),
      _VariantSpec('oliv', 'بدرسينج زيت الزيتون والليمون', 'Olive Oil Lemon Dressing', fAdd: 3.8),
      _VariantSpec('nut', 'مرشوش بالجوز وبذور اليقطين', 'Seed & Walnut Topped', pAdd: 2.1, cAdd: 1.4, fAdd: 4.8, fibAdd: 1.1),
      _VariantSpec('spcy', 'بنكهة فلفل حار وليمون', 'Spicy Chili Lime', cAdd: 0.6),
    ];

    return _generateMatrix(
      prefix: 'sb',
      category: FoodCategory.fastFood,
      bases: bases,
      variants: variants,
      defaultUnit: _plate,
    );
  }

  // ===========================================================================
  // 12. Sandwiches, Burgers, Wraps & Pizzas (25 dishes x 8 variants = 200)
  // ===========================================================================
  static List<FoodItemEntity> _sandwichesBurgersPizzas() {
    const bases = [
      _BaseFood('brg_cl', 'برجر لحم مشوي كلاسيك', 'Classic Beef Burger', 14.5, 22.0, 11.2, fiber: 1.5),
      _BaseFood('brg_tr', 'برجر ديك رومي لايت', 'Lean Turkey Burger', 15.8, 21.5, 6.2, fiber: 1.6),
      _BaseFood('brg_ch', 'برجر دجاج مشوي بالخس', 'Grilled Chicken Burger', 16.2, 22.0, 6.8, fiber: 1.6),
      _BaseFood('brg_veg', 'برجر نباتي بالفاصوليا السوداء', 'Black Bean Veggie Burger', 9.2, 26.5, 6.4, fiber: 5.2),
      _BaseFood('brg_slm', 'برجر سلمون بالأعشاب', 'Herb Salmon Burger', 14.8, 20.5, 8.8, fiber: 1.5),
      _BaseFood('sw_club', 'كلوب ساندوتش دجاج مشوي', 'Grilled Chicken Club', 14.2, 23.0, 8.4, fiber: 1.8),
      _BaseFood('sw_tuna', 'ساندوتش تونة لايت بالخضار', 'Light Tuna Sandwich', 13.8, 23.5, 5.2, fiber: 2.1),
      _BaseFood('sw_trky', 'ساندوتش تركي مدخن بالجبنة', 'Smoked Turkey Cheese Sandwich', 13.5, 24.5, 6.4, fiber: 2.0),
      _BaseFood('sw_rstb', 'ساندوتش روست بيف بالمستردة', 'Roast Beef Mustard Sandwich', 14.8, 23.0, 6.8, fiber: 1.8),
      _BaseFood('sw_egg', 'ساندوتش سلطة بيض بالخس', 'Egg Salad Sandwich', 10.6, 22.0, 9.8, fiber: 1.6),
      _BaseFood('sw_capr', 'بانيني كابريزي بالبيستو والموتزاريلا', 'Caprese Pesto Panini', 10.8, 25.5, 10.4, fiber: 1.8),
      _BaseFood('sw_grch', 'جريلد تشيز ساندوتش', 'Grilled Cheese Sandwich', 11.4, 26.5, 14.2, fiber: 1.5),
      _BaseFood('wrp_ch', 'راب دجاج مشوي بالخضار', 'Grilled Chicken Wrap', 14.5, 22.8, 6.2, fiber: 2.4),
      _BaseFood('wrp_shw', 'راب شاورما دجاج متبلة', 'Chicken Shawarma Wrap', 14.2, 24.0, 7.8, fiber: 2.0),
      _BaseFood('wrp_bf', 'راب ستيك فاهيتا بالفلفل', 'Beef Fajita Wrap', 13.8, 23.5, 7.4, fiber: 2.2),
      _BaseFood('wrp_hal', 'راب جبنة حلوم مشوية بالجرجير', 'Grilled Halloumi Wrap', 11.6, 23.0, 11.2, fiber: 2.2),
      _BaseFood('wrp_sal', 'راب سلمون مدخن بالجبنة الكريمي', 'Smoked Salmon Wrap', 12.2, 22.5, 8.2, fiber: 1.8),
      _BaseFood('wrp_hum', 'راب حمص وخضار مشوية نباتي', 'Roasted Veggie Hummus Wrap', 6.8, 27.5, 6.5, fiber: 4.5),
      _BaseFood('pz_veg', 'بيتزا خضار مشكلة', 'Garden Veggie Pizza', 9.8, 30.5, 8.2, fiber: 2.5),
      _BaseFood('pz_mar', 'بيتزا مارينارا بالثوم والريحان', 'Marinara Basil Pizza', 8.2, 34.0, 6.4, fiber: 2.2),
      _BaseFood('pz_bbq', 'بيتزا باربيكيو دجاج', 'BBQ Chicken Pizza', 13.2, 31.0, 8.8, fiber: 1.8),
      _BaseFood('pz_mus', 'بيتزا مشروم وترفل', 'Mushroom Pizza', 10.8, 29.5, 9.5, fiber: 2.1),
      _BaseFood('pz_tun', 'بيتزا تونة وبصل', 'Tuna Onion Pizza', 12.6, 28.5, 8.8, fiber: 1.9),
      _BaseFood('pz_grk', 'بيتزا يونانية بالفيتا والزيتون', 'Greek Feta Olive Pizza', 11.4, 29.0, 10.6, fiber: 2.2),
      _BaseFood('sub_st', 'ساندوتش فيلي تشيز ستيك', 'Philly Cheesesteak Sub', 13.8, 23.5, 10.2, fiber: 1.6),
    ];

    const variants = [
      _VariantSpec('reg', 'خبز كلاسيك', 'Classic Bun/Crust'),
      _VariantSpec('ww', 'بخبز الحبوب الكاملة الأسمر', 'Whole Wheat Bread', pAdd: 1.2, cMult: 0.94, fibAdd: 2.2),
      _VariantSpec('thin', 'عجينة / خبز رقيق خفيف', 'Thin Crust / Light Wrap', cMult: 0.84, fMult: 0.88),
      _VariantSpec('dbl', 'دبل بروتين', 'Double Protein', pAdd: 7.2, cMult: 0.85, fAdd: 2.4),
      _VariantSpec('lgt', 'لايت بصوص زبادي خفيف', 'Light Yogurt Sauce', fMult: 0.72),
      _VariantSpec('let', 'ملفوف بالخس (بدون خبز)', 'Lettuce Wrap (No Bread)', cMult: 0.25, fibAdd: 0.8),
      _VariantSpec('xch', 'بجبنة شيدر إضافية', 'Extra Cheese', pAdd: 2.4, fAdd: 4.5),
      _VariantSpec('avoc', 'مع شرائح أفوكادو', 'With Fresh Avocado', cAdd: 1.4, fAdd: 4.2, fibAdd: 1.6),
    ];

    return _generateMatrix(
      prefix: 'sw',
      category: FoodCategory.fastFood,
      bases: bases,
      variants: variants,
      defaultUnit: _sandwich,
    );
  }

  // ===========================================================================
  // 13. World & Eastern Home-Cooked Dishes (30 dishes x 7 styles = 210)
  // ===========================================================================
  static List<FoodItemEntity> _worldHomeDishes() {
    const bases = [
      _BaseFood('kabsa', 'كبسة عربية بالتوابل', 'Spiced Kabsa', 10.5, 19.8, 4.4, fiber: 1.0),
      _BaseFood('mandi', 'مندي أرز بسمتي', 'Smoked Mandi Rice', 10.2, 20.0, 4.8, fiber: 0.9),
      _BaseFood('biry', 'برياني متبل بالزعفران', 'Saffron Biryani', 10.6, 19.5, 5.0, fiber: 1.1),
      _BaseFood('maqlb', 'مقلوبة بالخضار والأرز', 'Maqluba Rice Pot', 9.2, 18.6, 4.8, fiber: 1.8),
      _BaseFood('cusc', 'كسكس بالمرق والخضار', 'Steamed Couscous Tagine', 6.8, 21.0, 2.8, fiber: 2.5),
      _BaseFood('tagn', 'طاجن مشكل بالخضار', 'Slow-Cooked Tagine', 11.4, 8.2, 5.4, fiber: 1.8),
      _BaseFood('mous', 'مسقعة بالفرن', 'Baked Moussaka', 7.4, 9.8, 7.6, fiber: 2.4),
      _BaseFood('dolma', 'ورق عنب / دولمة محشوة', 'Stuffed Grape Leaves', 3.4, 19.5, 5.2, fiber: 2.8),
      _BaseFood('zuc_st', 'كوسة محشوة أرز متبل', 'Stuffed Zucchini', 4.6, 14.5, 3.8, fiber: 1.9),
      _BaseFood('pep_st', 'فلفل ألوان محشو', 'Stuffed Bell Peppers', 6.2, 13.5, 3.6, fiber: 2.2),
      _BaseFood('shaw_p', 'طبق شاورما مشوي مع خضار', 'Shawarma Platter', 17.5, 8.5, 6.8, fiber: 1.2),
      _BaseFood('kofta', 'كفتة مشوية على الفحم', 'Chargrilled Kofta', 18.8, 2.5, 11.5, fiber: 0.4),
      _BaseFood('shish', 'شيش طاووق مشوي بالزبادي', 'Yogurt Shish Tawook', 21.0, 3.2, 5.2, fiber: 0.5),
      _BaseFood('kebab', 'كباب مشوي على السيخ', 'Grilled Skewer Kebab', 20.4, 2.2, 10.8, fiber: 0.3),
      _BaseFood('mujad', 'مجدرة عدس وبرغل / أرز', 'Mujadara Lentil Rice', 6.4, 24.5, 4.2, fiber: 5.2),
      _BaseFood('fett', 'فتة أرز وعيش محمص', 'Middle Eastern Fatteh', 8.6, 22.0, 6.8, fiber: 1.9),
      _BaseFood('bamya', 'طاجن بامية بصلصة الطماطم', 'Tomato Okra Stew', 4.8, 9.2, 3.6, fiber: 2.8),
      _BaseFood('fasly', 'فاصوليا بيضاء بالصلصة', 'Tomato White Bean Stew', 6.5, 16.5, 2.8, fiber: 4.5),
      _BaseFood('molok', 'ملوخية مطبوخة بالثوم والكزبرة', 'Garlic Coriander Molokhia', 3.6, 4.8, 2.4, fiber: 2.1),
      _BaseFood('spin_st', 'طاجن سبانخ بالحمص / اللحم', 'Spinach Stew', 6.2, 7.4, 3.8, fiber: 2.6),
      _BaseFood('pael', 'باييا إسبانية بالأرز والزعفران', 'Saffron Paella', 9.8, 18.5, 4.2, fiber: 1.2),
      _BaseFood('stew_b', 'يخنة لحم وخضار بطيئة الطهي', 'Slow Beef & Veggie Stew', 10.8, 8.8, 4.4, fiber: 1.6),
      _BaseFood('curry_i', 'كاري بالبهارات والطماطم', 'Spiced Tomato Curry', 11.5, 8.4, 6.2, fiber: 1.8),
      _BaseFood('strogn', 'بيف ستروجانوف بالمشروم', 'Mushroom Beef Stroganoff', 12.6, 6.8, 8.6, fiber: 0.9),
      _BaseFood('goulsh', 'جولاش مجري بالبابريكا', 'Hungarian Paprika Goulash', 11.4, 7.6, 5.2, fiber: 1.4),
      _BaseFood('chili', 'تشيلي بالفاصوليا والطماطم', 'Tomato Bean Chili', 9.2, 14.0, 3.8, fiber: 4.5),
      _BaseFood('stir_f', 'ستير فراي آسيوي بالصويا والزنجبيل', 'Ginger Soy Stir Fry', 11.2, 9.8, 4.2, fiber: 1.8),
      _BaseFood('teriy_p', 'طبق تيرياكي بالسمسم والخضار', 'Sesame Teriyaki Plate', 12.4, 13.2, 4.4, fiber: 1.6),
      _BaseFood('lasgn', 'لازانيا بالفرن', 'Oven Baked Lasagna', 9.6, 15.2, 7.2, fiber: 1.4),
      _BaseFood('sheph', 'فطيرة اللحم والبطاطس المهروسة', 'Potato Topped Shepherd Pie', 8.8, 13.8, 5.8, fiber: 1.5),
    ];

    const variants = [
      _VariantSpec('chk', 'بالدجاج الصافي', 'With Chicken', pAdd: 4.2, fMult: 0.85),
      _VariantSpec('bf', 'باللحم البقري قليل الدهن', 'With Lean Beef', pAdd: 4.5),
      _VariantSpec('lmb', 'بلحم الضأن', 'With Lamb', pAdd: 3.5, fAdd: 2.5),
      _VariantSpec('shrmp', 'بالجمبري', 'With Shrimp', pAdd: 4.8, fMult: 0.7),
      _VariantSpec('veg', 'نباتي بالخضار والحمص', 'Vegetarian Style', pMult: 0.65, cAdd: 3.5, fMult: 0.78, fibAdd: 1.8),
      _VariantSpec('lgt', 'تحضير صحي دهون قليلة', 'Healthy Light Prep', pMult: 1.05, fMult: 0.58),
      _VariantSpec('brn', 'مع أرز بني / كينوا', 'With Brown Rice / Quinoa', pAdd: 1.0, cMult: 0.95, fibAdd: 1.6),
    ];

    return _generateMatrix(
      prefix: 'wd',
      category: FoodCategory.egyptian,
      bases: bases,
      variants: variants,
      defaultUnit: _plate,
    );
  }

  // ===========================================================================
  // 14. Breakfast, Oats & Smoothies (20 bases x 7 styles = 140)
  // ===========================================================================
  static List<FoodItemEntity> _breakfastAndSmoothies() {
    const bases = [
      _BaseFood('ovrn_o', 'أوفرنايت أوتس (شوفان منقوع)', 'Overnight Oats', 5.2, 16.5, 2.8, fiber: 2.8),
      _BaseFood('oat_pr', 'عصيدة شوفان ساخنة بالحليب', 'Warm Milk Oat Porridge', 4.8, 15.5, 2.5, fiber: 2.5),
      _BaseFood('chia_p', 'بودينج بذور الشيا بالحليب', 'Chia Seed Pudding', 4.6, 11.2, 6.2, fiber: 7.4),
      _BaseFood('granl', 'جرانولا شوفان مخبوزة', 'Baked Oat Granola', 9.8, 62.0, 14.5, fiber: 7.5),
      _BaseFood('panc', 'بان كيك كلاسيك مخفوق', 'Classic Pancakes', 7.2, 29.0, 7.5, fiber: 1.5),
      _BaseFood('panc_o', 'بان كيك شوفان وموز صحي', 'Oat Banana Pancakes', 8.5, 24.5, 4.2, fiber: 3.2),
      _BaseFood('wafl', 'وافل بلجيكي مقرمش', 'Belgian Waffle', 6.8, 32.0, 10.5, fiber: 1.4),
      _BaseFood('crepe', 'كريب رقيق حلو / حادق', 'Thin French Crepe', 7.6, 26.0, 8.2, fiber: 1.0),
      _BaseFood('fr_tst', 'فرنش توست محمص بالبيض', 'Egg French Toast', 8.8, 25.0, 9.2, fiber: 1.4),
      _BaseFood('omlt', 'أومليت بيض بالخضار', 'Veggie Egg Omelette', 11.2, 2.8, 8.6, fiber: 0.8),
      _BaseFood('scrmb', 'بيض مخفوق (سكرامبلد)', 'Scrambled Eggs', 11.8, 1.5, 10.2),
      _BaseFood('frit', 'فريتاتا بالفرن بالسبانخ', 'Baked Spinach Frittata', 10.6, 3.2, 7.8, fiber: 1.0),
      _BaseFood('smth_g', 'سموذي أخضر بالسبانخ والأناناس', 'Green Spinach Pineapple Smoothie', 1.4, 11.5, 0.4, fiber: 1.8),
      _BaseFood('smth_b', 'سموذي التوت المختلط', 'Mixed Berry Smoothie', 2.2, 13.8, 0.8, fiber: 2.4),
      _BaseFood('smth_m', 'سموذي مانجو وزبادي', 'Mango Yogurt Smoothie', 2.8, 14.5, 1.2, fiber: 1.2),
      _BaseFood('smth_p', 'ميلك شيك بروتين بالموز', 'Banana Protein Shake', 9.2, 11.8, 1.4, fiber: 1.2),
      _BaseFood('yog_pf', 'بارفيه زبادي يوناني بالفاكهة', 'Greek Yogurt Berry Parfait', 7.4, 13.5, 2.6, fiber: 1.8),
      _BaseFood('av_tst', 'توست أفوكادو بالبيض المسلوق', 'Avocado Egg Toast', 8.4, 18.5, 10.2, fiber: 4.1),
      _BaseFood('pb_tst', 'توست أسمر بزبدة الفول السوداني', 'Peanut Butter Whole Toast', 12.2, 34.5, 16.5, fiber: 4.8),
      _BaseFood('bh_bowl', 'سموذي بول بالتوت وبذور الشيا', 'Berry Chia Smoothie Bowl', 4.2, 17.5, 3.4, fiber: 4.2),
    ];

    const variants = [
      _VariantSpec('cls', 'وصفة كلاسيك', 'Classic Recipe'),
      _VariantSpec('whey', 'بإضافة سكوب واي بروتين', 'With Whey Protein Scoop', pAdd: 8.5, cAdd: 1.2, fAdd: 0.6),
      _VariantSpec('ber', 'بالتوت والفراولة الطازجة', 'With Fresh Berries', cAdd: 2.4, fibAdd: 1.1),
      _VariantSpec('ban', 'بالموز والقرفة', 'With Banana & Cinnamon', cAdd: 4.5, fibAdd: 0.7),
      _VariantSpec('pb', 'بمعلقة زبدة فول سوداني', 'With Peanut Butter', pAdd: 3.2, cAdd: 1.8, fAdd: 6.2, fibAdd: 0.9),
      _VariantSpec('alm', 'باللوز المحمص وبذور الشيا', 'With Almonds & Chia', pAdd: 2.6, cAdd: 2.0, fAdd: 5.5, fibAdd: 2.1),
      _VariantSpec('nosug', 'خالي من السكر المضاف', 'No Added Sugar', cMult: 0.78),
    ];

    return _generateMatrix(
      prefix: 'bf',
      category: FoodCategory.bakery,
      bases: bases,
      variants: variants,
      defaultUnit: _bowl,
    );
  }

  // ===========================================================================
  // 15. Drinks, Coffees, Teas, Desserts & Snacks (32 items x 7 styles = 224)
  // ===========================================================================
  static List<FoodItemEntity> _drinksSweetsAndSnacks() {
    const bases = [
      _BaseFood('espr', 'إسبريسو', 'Espresso Coffee', 0.1, 0.2, 0.0, unit: PortionUnit(labelAr: 'شوت (45 مل)', gramsPerUnit: 45)),
      _BaseFood('amer', 'أمريكانو', 'Americano Coffee', 0.1, 0.2, 0.0, unit: _cup),
      _BaseFood('capp', 'كابتشينو بالحليب', 'Cappuccino', 2.4, 3.6, 2.2, unit: _cup),
      _BaseFood('latte', 'كافيه لاتيه', 'Cafe Latte', 2.8, 4.2, 2.4, unit: _cup),
      _BaseFood('fltw', 'فلات وايت', 'Flat White', 2.9, 4.0, 2.6, unit: _cup),
      _BaseFood('mocha', 'موكا شوكولاتة وقهوة', 'Cafe Mocha', 2.5, 9.5, 2.8, unit: _cup),
      _BaseFood('matc', 'ماتشا لاتيه ياباني', 'Matcha Green Tea Latte', 2.6, 5.2, 2.0, unit: _cup),
      _BaseFood('tea_b', 'شاي أسود مخمر', 'Black Tea', 0.0, 0.3, 0.0, unit: _cup),
      _BaseFood('tea_g', 'شاي أخضر طبيعي', 'Green Tea', 0.0, 0.2, 0.0, unit: _cup),
      _BaseFood('hibsc', 'كركديه طبيعي', 'Hibiscus Tea', 0.0, 0.8, 0.0, unit: _cup),
      _BaseFood('cham', 'شاي بابونج (كاموميل)', 'Chamomile Herbal Tea', 0.0, 0.2, 0.0, unit: _cup),
      _BaseFood('ging_t', 'مشروب زنجبيل وليمون دافئ', 'Ginger Lemon Infusion', 0.1, 1.4, 0.0, unit: _cup),
      _BaseFood('hotch', 'هوت شوكليت كاكاو', 'Hot Chocolate', 3.2, 11.5, 3.8, unit: _cup),
      _BaseFood('p_bar', 'بروتين بار رياضي', 'Sports Protein Bar', 32.0, 34.0, 10.5, fiber: 7.5, unit: PortionUnit(labelAr: 'بار (60 جم)', gramsPerUnit: 60)),
      _BaseFood('e_ball', 'كرات طاقة بالتمر والشوفان', 'Date Oat Energy Balls', 9.5, 52.0, 14.0, fiber: 6.8, unit: PortionUnit(labelAr: 'كرتان (50 جم)', gramsPerUnit: 50)),
      _BaseFood('popc', 'فشار ذرة خفيف', 'Air-Popped Popcorn', 11.5, 73.0, 4.5, fiber: 14.0, unit: PortionUnit(labelAr: 'بولة كبيرة (40 جم)', gramsPerUnit: 40)),
      _BaseFood('pretz_c', 'مقرمشات بريتزل مملحة', 'Baked Pretzel Twists', 9.5, 79.0, 2.8, fiber: 3.0, unit: PortionUnit(labelAr: 'كيس صغير (35 جم)', gramsPerUnit: 35)),
      _BaseFood('crckr', 'بسكويت مملح حبوب كاملة', 'Whole Grain Crackers', 9.8, 65.0, 11.5, fiber: 6.5, unit: PortionUnit(labelAr: '5 قطع (30 جم)', gramsPerUnit: 30)),
      _BaseFood('choc_dk', 'شوكولاتة داكنة 75%', 'Dark Chocolate 75%', 8.2, 42.0, 44.0, fiber: 11.5, unit: PortionUnit(labelAr: 'مربعان (20 جم)', gramsPerUnit: 20)),
      _BaseFood('choc_ml', 'شوكولاتة بالحليب', 'Milk Chocolate', 7.5, 59.0, 30.0, fiber: 3.2, unit: PortionUnit(labelAr: 'قطعة (35 جم)', gramsPerUnit: 35)),
      _BaseFood('brown', 'براونيز شوكولاتة', 'Chocolate Brownie', 5.8, 52.0, 21.5, fiber: 3.2, unit: PortionUnit(labelAr: 'قطعة (65 جم)', gramsPerUnit: 65)),
      _BaseFood('cheesk', 'تشيز كيك مخبوزة', 'Baked Cheesecake', 5.5, 25.5, 22.5, fiber: 0.5, unit: PortionUnit(labelAr: 'شريحة (110 جم)', gramsPerUnit: 110)),
      _BaseFood('muffn', 'مافن شوفان وتوت أزرق', 'Blueberry Oat Muffin', 6.5, 46.0, 11.5, fiber: 3.2, unit: PortionUnit(labelAr: 'حبة (85 جم)', gramsPerUnit: 85)),
      _BaseFood('cook_o', 'كوكيز شوفان وزبيب', 'Oatmeal Raisin Cookie', 6.4, 65.0, 16.5, fiber: 3.4, unit: PortionUnit(labelAr: 'قطعتان (50 جم)', gramsPerUnit: 50)),
      _BaseFood('cook_c', 'كوكيز شوكليت شيبس', 'Chocolate Chip Cookie', 5.4, 64.0, 22.5, fiber: 2.4, unit: PortionUnit(labelAr: 'قطعتان (50 جم)', gramsPerUnit: 50)),
      _BaseFood('gelat', 'جيلاتو إيطالي طبيعي', 'Italian Gelato', 4.2, 25.5, 6.8, unit: PortionUnit(labelAr: 'بولة (85 جم)', gramsPerUnit: 85)),
      _BaseFood('sorbt', 'سوربيه فواكه طبيعي', 'Fruit Sorbet', 0.4, 30.5, 0.2, fiber: 1.2, unit: PortionUnit(labelAr: 'بولة (85 جم)', gramsPerUnit: 85)),
      _BaseFood('frz_yog', 'فروزن يوجرت قليل الدسم', 'Low-Fat Frozen Yogurt', 4.2, 22.5, 2.8, unit: PortionUnit(labelAr: 'كوب صغير (120 جم)', gramsPerUnit: 120)),
      _BaseFood('wfl_b', 'كريم بروليه / كاسترد فرنسي', 'Creme Brulee Custard', 4.4, 19.5, 16.5, unit: _piece100),
      _BaseFood('kunafa', 'كنافة مقرمشة بالجبن / القشطة', 'Baked Kunafa', 6.2, 46.0, 15.8, fiber: 1.4, unit: _piece100),
      _BaseFood('rice_pd', 'بودينج أرز بالقرفة والفانيليا', 'Cinnamon Rice Pudding', 3.5, 21.0, 3.2, unit: PortionUnit(labelAr: 'علبة (150 جم)', gramsPerUnit: 150)),
      _BaseFood('komb', 'كومبوتشا شاي مخمر طبيعي', 'Probiotic Kombucha', 0.0, 3.8, 0.0, unit: _cup),
    ];

    const variants = [
      _VariantSpec('cls', 'أصلي / كلاسيك', 'Original Classic'),
      _VariantSpec('sf', 'خالي من السكر المضاف', 'Sugar-Free', cMult: 0.45),
      _VariantSpec('iced', 'مثلج منعش', 'Iced Refreshing'),
      _VariantSpec('alm', 'بحليب اللوز / نباتي', 'Plant-Based / Almond Milk', fMult: 0.72, cMult: 0.8),
      _VariantSpec('oat', 'بحليب الشوفان', 'Oat Milk Blend', cAdd: 1.5, fMult: 0.78),
      _VariantSpec('lf', 'لايت قليل الدسم والسعرات', 'Light Low-Calorie', fMult: 0.45, cMult: 0.75),
      _VariantSpec('prot', 'مدعم بالبروتين', 'Protein Boosted', pAdd: 6.5),
    ];

    return _generateMatrix(
      prefix: 'ds',
      category: FoodCategory.drinksSnacks,
      bases: bases,
      variants: variants,
      defaultUnit: _cup,
    );
  }
}
