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
      final initialCount = cubit.state.currentLog.items.length;
      final initialWater = cubit.state.currentLog.waterMl;

      final chicken = EgyptianFoodLocalDataSource.builtInFoods
          .firstWhere((f) => f.id == 'prot_chicken_breast');
      await cubit.addFoodItem(
        food: chicken,
        grams: 200,
        slot: MealSlot.lunch,
      );

      expect(cubit.state.currentLog.items, hasLength(initialCount + 1));
      expect(cubit.state.currentLog.isPendingSync, isTrue);

      final added = cubit.state.currentLog.items.last;
      await cubit.updateItemWeight(added.id, 150);
      expect(cubit.state.currentLog.items.last.weightGrams, 150);

      await cubit.addWater(250);
      expect(cubit.state.currentLog.waterMl, initialWater + 250);

      await cubit.syncNow();
      expect(cubit.state.currentLog.isPendingSync, isFalse);

      await cubit.removeItem(added.id);
      expect(cubit.state.currentLog.items, hasLength(initialCount));
      await cubit.close();
    });
  });
}
