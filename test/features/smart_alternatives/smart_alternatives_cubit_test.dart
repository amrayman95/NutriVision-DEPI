import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/smart_alternatives/data/datasources/smart_alternatives_local_datasource.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/cubit/meal_recommendation_cubit.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';

void main() {
  group('Module 5 Smart Alternatives & Macro-Fit Engine', () {
    test('SmartSwapEntity calculates positive calorie savings', () {
      final storage = InMemoryLocalStorageService();
      final cubit = SmartAlternativeCubit(
        dataSource: SmartAlternativesLocalDataSource(storage),
      );

      expect(cubit.state.swaps, isNotEmpty);
      for (final swap in cubit.state.swaps) {
        expect(swap.caloriesSaved, greaterThan(0));
      }
      cubit.close();
    });

    test('MealRecommendationCubit scales portion grams to fit remaining budget',
        () {
      final cubit = MealRecommendationCubit();
      cubit.recalculate(remainingCalories: 350, remainingProteinGrams: 40);

      expect(cubit.state.recommendations, isNotEmpty);
      for (final rec in cubit.state.recommendations) {
        expect(rec.recommendedGrams, greaterThanOrEqualTo(60));
        expect(rec.calories, lessThanOrEqualTo(400));
      }
      cubit.close();
    });
  });
}
