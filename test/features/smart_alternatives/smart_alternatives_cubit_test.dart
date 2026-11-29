import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/food_database/data/datasources/egyptian_food_local_datasource.dart';
import 'package:nutrivision/features/smart_alternatives/data/datasources/smart_alternatives_local_datasource.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/cubit/meal_recommendation_cubit.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';

class _MockCloudSync extends Mock implements CloudSyncService {}

void main() {
  setUpAll(() {
    registerFallbackValue(EgyptianFoodLocalDataSource.builtInFoods.first);
  });

  group('Module 5 Smart Alternatives, Real Favorites & Macro-Fit Engine', () {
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

    test('Real Favorites starts empty and persists add/remove to Hive & Firestore',
        () async {
      final storage = InMemoryLocalStorageService();
      final mockCloud = _MockCloudSync();
      when(() => mockCloud.fetchFavorites('uid_1'))
          .thenAnswer((_) async => const []);
      when(() => mockCloud.saveFavorite('uid_1', any()))
          .thenAnswer((_) async {});
      when(() => mockCloud.deleteFavorite('uid_1', any()))
          .thenAnswer((_) async {});

      final dataSource = SmartAlternativesLocalDataSource(
        storage,
        cloudSync: mockCloud,
        uidProvider: () => 'uid_1',
      );
      final cubit = SmartAlternativeCubit(dataSource: dataSource);
      await cubit.loadFavorites();

      expect(cubit.state.favorites, isEmpty);

      final chicken = EgyptianFoodLocalDataSource.builtInFoods
          .firstWhere((f) => f.id == 'prot_chicken_breast');

      final added = await cubit.toggleFavorite(chicken);
      expect(added, isTrue);
      expect(cubit.state.favorites, [chicken]);
      expect(cubit.state.isFavorite(chicken.id), isTrue);
      verify(() => mockCloud.saveFavorite('uid_1', chicken)).called(1);

      // Reload from fresh cubit backed by same local storage
      final reloaded = SmartAlternativeCubit(
        dataSource: SmartAlternativesLocalDataSource(storage),
      );
      await reloaded.loadFavorites();
      expect(reloaded.state.favorites, [chicken]);
      await reloaded.close();

      final stillAdded = await cubit.toggleFavorite(chicken);
      expect(stillAdded, isFalse);
      expect(cubit.state.favorites, isEmpty);
      verify(() => mockCloud.deleteFavorite('uid_1', chicken.id)).called(1);

      await cubit.close();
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
