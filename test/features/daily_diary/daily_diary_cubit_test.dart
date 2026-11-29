import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/cubit/daily_diary_cubit.dart';

import 'test_cloud_sync_service.dart';

void main() {
  group('DailyDiaryCubit', () {
    test(
      'keeps meals and water scoped to their date and persists them',
      () async {
        final storage = InMemoryLocalStorageService();
        final repository = DailyDiaryRepository(
          storage,
          uidProvider: () => null,
        );
        final december = DateTime(2024, 12, 31);
        final january = DateTime(2025, 1, 1);
        await repository.saveLog(
          _log(
            december,
            items: [_meal('december-meal', calories: 100)],
            water: 500,
          ),
        );
        await repository.saveLog(
          _log(
            january,
            items: [_meal('january-meal', calories: 75)],
            water: 1250,
          ),
        );
        final cubit = DailyDiaryCubit(repository: repository);
        await cubit.loadInitial();

        await cubit.selectDate(december);
        expect(cubit.state.currentLog.totalCalories, 100);
        await cubit.addLoggedItem(_meal('new-meal', calories: 200));
        expect(cubit.state.currentLog.totalCalories, 300);
        expect(cubit.state.currentLog.totalProteinGrams, 20);
        expect(cubit.state.currentLog.totalCarbsGrams, 40);
        expect(cubit.state.currentLog.totalFatsGrams, 10);
        await cubit.updateItemWeight('new-meal', 50);
        expect(cubit.state.currentLog.totalCalories, 200);
        expect(cubit.state.currentLog.totalProteinGrams, 15);
        expect(cubit.state.currentLog.totalCarbsGrams, 30);
        expect(cubit.state.currentLog.totalFatsGrams, 7.5);
        await cubit.addWater(250);
        expect(cubit.state.currentLog.waterMl, 750);
        await cubit.removeItem('new-meal');
        expect(cubit.state.currentLog.totalCalories, 100);
        expect(cubit.state.currentLog.totalProteinGrams, 10);
        expect(cubit.state.currentLog.totalCarbsGrams, 20);
        expect(cubit.state.currentLog.totalFatsGrams, 5);
        expect(cubit.state.currentLog.isPendingSync, isTrue);

        await cubit.shiftSelectedDateBy(1);
        expect(cubit.state.selectedDate, january);
        expect(cubit.state.currentLog.totalCalories, 75);
        expect(cubit.state.currentLog.waterMl, 1250);
        await cubit.shiftSelectedDateBy(-1);
        expect(cubit.state.selectedDate, december);
        expect(cubit.state.currentLog.totalCalories, 100);
        expect(cubit.state.currentLog.waterMl, 750);

        await cubit.close();
        final reopened = DailyDiaryCubit(repository: repository);
        await reopened.loadInitial();
        await reopened.selectDate(december);
        expect(reopened.state.currentLog.totalCalories, 100);
        expect(reopened.state.currentLog.waterMl, 750);
        expect(reopened.state.currentLog.isPendingSync, isTrue);
        expect(
          reopened
              .state
              .allLogs[DailyDiaryRepository.formatDateKey(january)]!
              .waterMl,
          1250,
        );
        await reopened.close();
      },
    );

    test(
      'date stepping crosses month, leap-day, and year boundaries',
      () async {
        final cubit = DailyDiaryCubit(
          repository: DailyDiaryRepository(InMemoryLocalStorageService()),
        );
        await cubit.selectDate(DateTime(2024, 2, 28));
        await cubit.shiftSelectedDateBy(1);
        expect(cubit.state.selectedDate, DateTime(2024, 2, 29));
        await cubit.shiftSelectedDateBy(1);
        expect(cubit.state.selectedDate, DateTime(2024, 3, 1));
        await cubit.selectDate(DateTime(2024, 12, 31));
        await cubit.shiftSelectedDateBy(1);
        expect(cubit.state.selectedDate, DateTime(2025, 1, 1));
        await cubit.shiftSelectedDateBy(-1);
        expect(cubit.state.selectedDate, DateTime(2024, 12, 31));
        await cubit.close();
      },
    );

    test('retries pending writes when connectivity returns', () async {
      final storage = InMemoryLocalStorageService();
      final cloud = TestCloudSyncService();
      var attempts = 0;
      final firstAttempt = Completer<void>();
      final finishFirstAttempt = Completer<void>();
      cloud.beforeSaveLog = (uid, log) async {
        attempts++;
        if (attempts == 1) {
          firstAttempt.complete();
          await finishFirstAttempt.future;
          throw StateError('Firestore is not reachable');
        }
      };
      final repository = DailyDiaryRepository(
        storage,
        cloudSync: cloud,
        uidProvider: () => 'user-1',
      );
      final log = _log(DateTime.now(), water: 250);
      await repository.saveLog(log);
      final connectivity = StreamController<List<ConnectivityResult>>.broadcast(
        sync: true,
      );
      final cubit = DailyDiaryCubit(
        repository: repository,
        connectivityChanges: connectivity.stream,
      );

      await cubit.loadInitial();
      await firstAttempt.future;
      final syncedState = cubit.stream.firstWhere(
        (state) => !state.isSyncing && !state.currentLog.isPendingSync,
      );
      connectivity.add(const [ConnectivityResult.wifi]);
      finishFirstAttempt.complete();
      await syncedState.timeout(const Duration(seconds: 2));
      expect(attempts, 2);
      expect(cubit.state.currentLog.isPendingSync, isFalse);

      await cubit.close();
      await connectivity.close();
    });

    test(
      'syncs pending records after authentication becomes available',
      () async {
        final storage = InMemoryLocalStorageService();
        final cloud = TestCloudSyncService();
        String? uid;
        final repository = DailyDiaryRepository(
          storage,
          cloudSync: cloud,
          uidProvider: () => uid,
        );
        final log = _log(DateTime.now(), water: 500);
        await repository.saveLog(log);
        final cubit = DailyDiaryCubit(repository: repository);
        await cubit.loadInitial();
        expect(cubit.state.currentLog.isPendingSync, isTrue);
        expect(cloud.attemptedLogs, isEmpty);

        final syncedState = cubit.stream.firstWhere(
          (state) => !state.isSyncing && !state.currentLog.isPendingSync,
        );
        uid = 'authenticated-user';
        await cubit.loadInitial();
        await syncedState.timeout(const Duration(seconds: 2));

        expect(cloud.savedLogs.single.dateKey, log.dateKey);
        expect(cubit.state.currentLog.isPendingSync, isFalse);
        await cubit.close();
      },
    );
  });
}

DailyLogEntity _log(
  DateTime date, {
  List<LoggedMealItemEntity> items = const [],
  required int water,
}) {
  return DailyLogEntity(
    dateKey: DailyDiaryRepository.formatDateKey(date),
    items: items,
    waterMl: water,
  );
}

LoggedMealItemEntity _meal(String id, {required double calories}) {
  return LoggedMealItemEntity(
    id: id,
    nameAr: id,
    slot: MealSlot.lunch,
    weightGrams: 100,
    caloriesPer100g: calories,
    proteinPer100g: 10,
    carbsPer100g: 20,
    fatsPer100g: 5,
    loggedAt: DateTime(2024, 12, 31, 12),
  );
}
