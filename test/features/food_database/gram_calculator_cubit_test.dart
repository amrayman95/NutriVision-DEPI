import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/food_database/data/datasources/egyptian_food_local_datasource.dart';
import 'package:nutrivision/features/food_database/domain/entities/food_item_entity.dart';
import 'package:nutrivision/features/food_database/presentation/cubit/food_search_cubit.dart';
import 'package:nutrivision/features/food_database/presentation/cubit/gram_calculator_cubit.dart';

void main() {
  group('Module 3 Egyptian Food Database & Gram Calculator', () {
    test('GramCalculatorCubit updates calories & macros live across Egyptian units',
        () {
      final taboonBread = EgyptianFoodLocalDataSource.builtInFoods
          .firstWhere((f) => f.id == 'eg_taboon_bread');
      final cubit = GramCalculatorCubit(taboonBread);

      // Default is 1 loaf (60g) -> 270 * 0.6 = 162 kcal
      expect(cubit.state.totalGrams, 60.0);
      expect(cubit.state.calories, closeTo(162.0, 0.1));

      // 2 loaves = 120g -> 324 kcal
      cubit.updateQuantity(2);
      expect(cubit.state.totalGrams, 120.0);
      expect(cubit.state.calories, closeTo(324.0, 0.1));

      // Direct gram override to 100g -> 270 kcal
      cubit.setTotalGramsDirectly(100);
      expect(cubit.state.calories, closeTo(270.0, 0.1));
      cubit.close();
    });

    test('FoodSearchCubit filters categories & persists Custom Meal', () async {
      final storage = InMemoryLocalStorageService();
      final ds = EgyptianFoodLocalDataSource(storage);
      final searchCubit = FoodSearchCubit(
        dataSource: ds,
        debounceDuration: Duration.zero,
      );

      searchCubit.selectCategory(FoodCategory.bakery);
      expect(
        searchCubit.state.results.every((f) => f.category == FoodCategory.bakery),
        isTrue,
      );

      final oats = ds.getAllFoods().firstWhere((f) => f.id == 'carb_oats');
      final milk = ds.getAllFoods().firstWhere((f) => f.id == 'dairy_milk');
      await searchCubit.saveCustomMeal(
        nameAr: 'شوفان باللبن',
        components: [(food: oats, grams: 100), (food: milk, grams: 200)],
      );

      searchCubit.selectCategory(FoodCategory.customMeals);
      expect(searchCubit.state.results, hasLength(1));
      expect(searchCubit.state.results.first.nameAr, 'شوفان باللبن');
      await searchCubit.close();
    });
  });
}
