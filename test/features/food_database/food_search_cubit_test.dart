import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/food_database/data/datasources/egyptian_food_local_datasource.dart';
import 'package:nutrivision/features/food_database/data/datasources/global_food_remote_datasource.dart';
import 'package:nutrivision/features/food_database/domain/entities/food_item_entity.dart';
import 'package:nutrivision/features/food_database/presentation/cubit/food_search_cubit.dart';
import 'package:nutrivision/features/food_database/presentation/widgets/food_image_widget.dart';

class _StubGlobalFoodRemoteDataSource implements GlobalFoodRemoteDataSource {
  @override
  Future<List<FoodItemEntity>> searchOpenFoodFacts(String query) async {
    return [
      FoodItemEntity(
        id: 'off_stub_1',
        nameAr: 'نوتيلا شوكولاتة بالبندق',
        nameEn: 'Nutella ($query)',
        category: FoodCategory.fastFood,
        caloriesPer100g: 539,
        proteinPer100g: 6.3,
        carbsPer100g: 57.5,
        fatsPer100g: 30.9,
        availableUnits: const [
          PortionUnit(labelAr: 'معلقة (15 جم)', gramsPerUnit: 15),
          PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
        ],
      ),
    ];
  }

  @override
  Future<List<FoodItemEntity>> searchWithAi(String query) async {
    return [
      FoodItemEntity(
        id: 'ai_mansaf_0',
        nameAr: 'منسف أردني بالجميد واللحم',
        nameEn: 'Jordanian Mansaf',
        category: FoodCategory.fastFood,
        caloriesPer100g: 188,
        proteinPer100g: 10.5,
        carbsPer100g: 18.0,
        fatsPer100g: 8.2,
        availableUnits: const [
          PortionUnit(labelAr: 'طبق (350 جم)', gramsPerUnit: 350),
          PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
        ],
      ),
    ];
  }
}

void main() {
  group('Expanded Global Food Database & Search', () {
    test(
        'builtInFoods contains 3000+ unique valid foods and preserves legacy IDs',
        () {
      final foods = EgyptianFoodLocalDataSource.builtInFoods;
      expect(foods.length, greaterThanOrEqualTo(3000));

      final ids = foods.map((f) => f.id).toSet();
      expect(ids.length, foods.length);

      // Indices used directly by CustomMealBuilderScreen default template
      expect(foods[14].id, 'carb_oats');
      expect(foods[15].id, 'dairy_milk');
      expect(foods[20].id, 'fruit_banana');

      for (final legacyId in const [
        'eg_taboon_bread',
        'eg_baladi_bread',
        'eg_fino_bread',
        'eg_foul_medames',
        'eg_taameya',
        'eg_koshary',
        'eg_molokhia',
        'eg_qareesh_cheese',
        'prot_chicken_breast',
        'prot_boiled_eggs',
        'prot_tuna',
        'prot_grilled_beef',
        'prot_tilapia',
        'prot_greek_yogurt',
        'carb_oats',
        'dairy_milk',
        'carb_white_rice',
        'carb_basmati_rice',
        'eg_sweet_potato',
        'fat_peanut_butter',
        'fruit_banana',
        'fruit_dates',
      ]) {
        expect(ids, contains(legacyId));
      }

      // Every entry must have valid Arabic/English names, units, and nutrition
      for (final f in foods) {
        expect(f.nameAr.trim(), isNotEmpty, reason: 'Empty nameAr for ${f.id}');
        expect((f.nameEn ?? '').trim(), isNotEmpty,
            reason: 'Empty nameEn for ${f.id}');
        expect(f.availableUnits, isNotEmpty, reason: 'No units for ${f.id}');
        expect(f.caloriesPer100g, inInclusiveRange(0, 950),
            reason: 'Invalid kcal for ${f.id}');
        expect(f.proteinPer100g, inInclusiveRange(0, 100),
            reason: 'Invalid protein for ${f.id}');
        expect(f.carbsPer100g, inInclusiveRange(0, 100),
            reason: 'Invalid carbs for ${f.id}');
        expect(f.fatsPer100g, inInclusiveRange(0, 100),
            reason: 'Invalid fats for ${f.id}');
      }

      // Major categories should all be richly populated
      for (final cat in const [
        FoodCategory.egyptian,
        FoodCategory.bakery,
        FoodCategory.protein,
        FoodCategory.dairy,
        FoodCategory.fruitsVeg,
        FoodCategory.fatsNuts,
        FoodCategory.fastFood,
        FoodCategory.drinksSnacks,
      ]) {
        expect(
          foods.where((f) => f.category == cat).length,
          greaterThanOrEqualTo(50),
          reason: 'Expected >=50 items in ${cat.name}',
        );
      }
    });

    test('Arabic and English search finds global dishes rapidly', () {
      final storage = InMemoryLocalStorageService();
      final cubit = FoodSearchCubit(
        dataSource: EgyptianFoodLocalDataSource(storage),
        debounceDuration: Duration.zero,
      );

      for (final query in const [
        'سلمون',
        'quinoa',
        'أفوكادو',
        'بروكلي',
        'تيرياكي',
        'ريزوتو',
        'بيبيمباب',
      ]) {
        cubit.onQueryChanged(query);
        expect(cubit.state.results, isNotEmpty,
            reason: 'Expected results for $query');
      }
      cubit.close();
    });

    test('Arabic normalization matches without hamza or taa marbuta', () {
      final storage = InMemoryLocalStorageService();
      final cubit = FoodSearchCubit(
        dataSource: EgyptianFoodLocalDataSource(storage),
        debounceDuration: Duration.zero,
      );

      cubit.onQueryChanged('ارز');
      expect(
        cubit.state.results.any((f) => f.nameAr.contains('أرز')),
        isTrue,
      );

      cubit.onQueryChanged('طعميه');
      expect(
        cubit.state.results.any((f) => f.id == 'eg_taameya'),
        isTrue,
      );
      cubit.close();
    });

    test(
        'FoodSearchCubit fetches global OpenFoodFacts results and AI global dish results',
        () async {
      final storage = InMemoryLocalStorageService();
      final cubit = FoodSearchCubit(
        dataSource: EgyptianFoodLocalDataSource(storage),
        remoteDataSource: _StubGlobalFoodRemoteDataSource(),
        debounceDuration: const Duration(milliseconds: 5),
      );

      cubit.onQueryChanged('منسف');
      await Future<void>.delayed(const Duration(milliseconds: 30));

      expect(cubit.state.remoteResults.any((f) => f.id == 'off_stub_1'), isTrue);

      await cubit.searchGlobalWithAi();
      expect(cubit.state.remoteResults.first.id, 'ai_mansaf_0');
      expect(cubit.state.remoteResults.first.nameAr, 'منسف أردني بالجميد واللحم');
      expect(cubit.state.aiError, isNull);
      await cubit.close();
    });

    test('GlobalFoodRemoteDataSourceImpl parses structured AI JSON accurately',
        () async {
      final remote = GlobalFoodRemoteDataSourceImpl(
        dio: Dio(),
        generateJsonOverride: (_) async => '''
{
  "foods": [
    {
      "name_ar": "سوشي سلمون ماكي",
      "name_en": "Salmon Maki Sushi",
      "calories_per_100g": 145,
      "protein_per_100g": 7.5,
      "carbs_per_100g": 23.0,
      "fats_per_100g": 2.5,
      "fiber_per_100g": 0.8,
      "serving_label_ar": "قطعة",
      "serving_grams": 30
    }
  ]
}
''',
      );

      final items = await remote.searchWithAi('سوشي');
      expect(items, hasLength(1));
      expect(items.first.nameAr, 'سوشي سلمون ماكي');
      expect(items.first.caloriesPer100g, 145);
      expect(items.first.availableUnits.first.gramsPerUnit, 30);
    });

    test('Every built-in food resolves to an existing bundled photo asset', () {
      for (final asset in FoodImageResolver.allAssets) {
        expect(
          File(asset).existsSync(),
          isTrue,
          reason: 'Missing bundled food asset on disk: $asset',
        );
      }

      final validSet = FoodImageResolver.allAssets.toSet();
      final foods = EgyptianFoodLocalDataSource.builtInFoods;
      for (final food in foods) {
        final resolved = FoodImageResolver.assetPathFor(food);
        expect(validSet, contains(resolved));
      }

      FoodItemEntity byId(String id) =>
          foods.firstWhere((f) => f.id == id);

      expect(
        FoodImageResolver.assetPathFor(byId('prot_chicken_breast')),
        'assets/foods/chicken.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('ff_pizza_margherita')),
        'assets/foods/pizza.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('ff_sushi_salmon')),
        'assets/foods/sushi_asian.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('eg_foul_medames')),
        'assets/foods/legumes_foul.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('fruit_banana')),
        'assets/foods/fruits_fresh.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('carb_oats')),
        'assets/foods/oats_breakfast.jpg',
      );
      expect(
        FoodImageResolver.assetPathFor(byId('ds_espresso')),
        'assets/foods/coffee_tea.jpg',
      );
    });
  });
}
