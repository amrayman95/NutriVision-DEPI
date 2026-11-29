import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/cubit/daily_diary_cubit.dart';
import 'package:nutrivision/features/food_database/data/datasources/egyptian_food_local_datasource.dart';

void main() {
  group('Module 4 DailyDiaryCubit', () {
    test('adds/updates/removes meals, tracks water, and syncs offline state',
        () async {
      final storage = InMemoryLocalStorageService();
      final repo = DailyDiaryRepository(storage);
      final cubit = DailyDiaryCubit(repository: repo);

      await cubit.loadInitial();
      expect(cubit.state.currentLog.items, isEmpty);
      expect(cubit.state.streakDays, 0);

      final chicken = EgyptianFoodLocalDataSource.builtInFoods
          .firstWhere((f) => f.id == 'prot_chicken_breast');
      await cubit.addFoodItem(
        food: chicken,
        grams: 200,
        slot: MealSlot.lunch,
      );

      expect(cubit.state.currentLog.items, hasLength(1));
      expect(cubit.state.streakDays, 1);
      expect(cubit.state.currentLog.isPendingSync, isTrue);

      final added = cubit.state.currentLog.items.last;
      await cubit.updateItemWeight(added.id, 150);
      expect(cubit.state.currentLog.items.last.weightGrams, 150);

      await cubit.addWater(250);
      expect(cubit.state.currentLog.waterMl, 250);

      await cubit.syncNow();
      expect(cubit.state.currentLog.isPendingSync, isFalse);

      await cubit.removeItem(added.id);
      expect(cubit.state.currentLog.items, isEmpty);
      await cubit.close();
    });

    test('one-time cleanup removes legacy seed_* entries while keeping real meals',
        () async {
      final storage = InMemoryLocalStorageService();
      final repo = DailyDiaryRepository(storage);
      final todayKey = DailyDiaryRepository.formatDateKey(DateTime.now());
      final yesterdayKey = DailyDiaryRepository.formatDateKey(
        DateTime.now().subtract(const Duration(days: 1)),
      );

      // Simulate legacy seeded data alongside one real logged meal
      await repo.saveLog(
        DailyLogEntity(
          dateKey: yesterdayKey,
          waterMl: 2500,
          items: [
            LoggedMealItemEntity(
              id: 'seed_${yesterdayKey}_1',
              nameAr: 'وجبة تجريبية',
              slot: MealSlot.breakfast,
              weightGrams: 100,
              caloriesPer100g: 200,
              proteinPer100g: 10,
              carbsPer100g: 20,
              fatsPer100g: 5,
              loggedAt: DateTime.now(),
            ),
          ],
        ),
      );
      await repo.saveLog(
        DailyLogEntity(
          dateKey: todayKey,
          waterMl: 500,
          items: [
            LoggedMealItemEntity(
              id: 'seed_${todayKey}_b1',
              nameAr: 'فول قديم',
              slot: MealSlot.breakfast,
              weightGrams: 100,
              caloriesPer100g: 138,
              proteinPer100g: 7,
              carbsPer100g: 17,
              fatsPer100g: 4,
              loggedAt: DateTime.now(),
            ),
            LoggedMealItemEntity(
              id: 'real_user_meal_1',
              nameAr: 'صدور دجاج مشوية',
              slot: MealSlot.lunch,
              weightGrams: 200,
              caloriesPer100g: 165,
              proteinPer100g: 31,
              carbsPer100g: 0,
              fatsPer100g: 3.6,
              loggedAt: DateTime.now(),
            ),
          ],
        ),
      );

      final cubit = DailyDiaryCubit(repository: repo);
      await cubit.loadInitial();

      expect(cubit.state.allLogs.containsKey(yesterdayKey), isFalse);
      expect(cubit.state.currentLog.items.map((e) => e.id).toList(),
          ['real_user_meal_1']);
      expect(cubit.state.streakDays, 1);
      await cubit.close();
    });
  });
}
