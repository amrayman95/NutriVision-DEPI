import 'dart:io';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'test_cloud_sync_service.dart';

void main() {
  group('DailyDiaryRepository', () {
    test(
      'keeps pending changes locally when there is no authenticated UID',
      () async {
        final storage = InMemoryLocalStorageService();
        final cloud = TestCloudSyncService();
        final repository = DailyDiaryRepository(
          storage,
          cloudSync: cloud,
          uidProvider: () => null,
        );
        final log = _log('2026-04-30', waterMl: 500);

        await repository.saveLog(log);
        final result = await repository.syncPendingLogs();

        expect(
          (await repository.loadLocalLogs())[log.dateKey]!.isPendingSync,
          isTrue,
        );
        expect(cloud.attemptedLogs, isEmpty);
        expect(result.pendingCount, 1);
        expect(result.syncedCount, 0);
        expect(result.shouldRetry, isFalse);
      },
    );

    test(
      'does not mark records synced when Firebase service is unavailable',
      () async {
        final storage = InMemoryLocalStorageService();
        final repository = DailyDiaryRepository(
          storage,
          cloudSync: const NoOpCloudSyncService(),
          uidProvider: () => 'local-user',
        );
        final log = _log('2026-04-30', waterMl: 750);

        await repository.saveLog(log);
        final result = await repository.syncPendingLogs();

        expect(
          (await repository.loadLocalLogs())[log.dateKey]!.isPendingSync,
          isTrue,
        );
        expect(result.isCloudSyncAvailable, isFalse);
        expect(result.syncedCount, 0);
      },
    );

    test(
      'clears only records whose individual Firestore writes succeed',
      () async {
        final storage = InMemoryLocalStorageService();
        final cloud = TestCloudSyncService();
        cloud.beforeSaveLog = (uid, log) async {
          if (log.dateKey == '2026-05-01') {
            throw StateError('Firestore unavailable');
          }
        };
        final repository = DailyDiaryRepository(
          storage,
          cloudSync: cloud,
          uidProvider: () => 'user-1',
        );
        await repository.saveLog(_log('2026-05-01', waterMl: 250));
        await repository.saveLog(_log('2026-05-02', waterMl: 500));

        final result = await repository.syncPendingLogs();
        final local = await repository.loadLocalLogs();

        expect(local['2026-05-01']!.isPendingSync, isTrue);
        expect(local['2026-05-02']!.isPendingSync, isFalse);
        expect(result.failedCount, 1);
        expect(result.syncedCount, 1);
        expect(result.pendingCount, 1);
        expect(cloud.savedLogs.map((log) => log.dateKey), ['2026-05-02']);

        cloud.beforeSaveLog = null;
        final retry = await repository.syncPendingLogs();
        expect(
          (await repository.loadLocalLogs())['2026-05-01']!.isPendingSync,
          isFalse,
        );
        expect(retry.pendingCount, 0);
        expect(retry.syncedCount, 1);
      },
    );

    test('coalesces overlapping sync calls', () async {
      final storage = InMemoryLocalStorageService();
      final cloud = TestCloudSyncService();
      final started = Completer<void>();
      final finishWrite = Completer<void>();
      cloud.beforeSaveLog = (uid, log) async {
        if (!started.isCompleted) started.complete();
        await finishWrite.future;
      };
      final repository = DailyDiaryRepository(
        storage,
        cloudSync: cloud,
        uidProvider: () => 'user-1',
      );
      await repository.saveLog(_log('2026-05-03', waterMl: 250));

      final first = repository.syncPendingLogs();
      await started.future;
      final second = repository.syncPendingLogs();

      expect(identical(first, second), isTrue);
      finishWrite.complete();
      await Future.wait([first, second]);
      expect(cloud.attemptedLogs, hasLength(1));
    });

    test(
      'does not clear a newer local edit after an older write succeeds',
      () async {
        final storage = InMemoryLocalStorageService();
        final cloud = TestCloudSyncService();
        final started = Completer<void>();
        final finishWrite = Completer<void>();
        cloud.beforeSaveLog = (uid, log) async {
          if (!started.isCompleted) started.complete();
          await finishWrite.future;
        };
        final repository = DailyDiaryRepository(
          storage,
          cloudSync: cloud,
          uidProvider: () => 'user-1',
        );
        final oldLog = _log('2026-05-04', waterMl: 250);
        await repository.saveLog(oldLog);

        final syncing = repository.syncPendingLogs();
        await started.future;
        await repository.saveLog(oldLog.copyWith(waterMl: 1000));
        finishWrite.complete();
        final firstResult = await syncing;

        final afterOldWrite = (await repository
            .loadLocalLogs())[oldLog.dateKey]!;
        expect(afterOldWrite.waterMl, 1000);
        expect(afterOldWrite.isPendingSync, isTrue);
        expect(firstResult.pendingCount, 1);

        cloud.beforeSaveLog = null;
        await repository.syncPendingLogs();
        final afterRetry = (await repository.loadLocalLogs())[oldLog.dateKey]!;
        expect(afterRetry.waterMl, 1000);
        expect(afterRetry.isPendingSync, isFalse);
        expect(cloud.savedLogs.last.waterMl, 1000);
      },
    );

    test('pending local data wins over an older remote record', () async {
      final storage = InMemoryLocalStorageService();
      final cloud = TestCloudSyncService()
        ..remoteLogs['2026-05-05'] = _log('2026-05-05', waterMl: 0);
      final repository = DailyDiaryRepository(
        storage,
        cloudSync: cloud,
        uidProvider: () => 'user-1',
      );
      await repository.saveLog(_log('2026-05-05', waterMl: 1250));

      final loaded = await repository.loadAllLogs();

      expect(loaded['2026-05-05']!.waterMl, 1250);
      expect(loaded['2026-05-05']!.isPendingSync, isTrue);
    });

    test('preserves local records when fetching remote logs fails', () async {
      final storage = InMemoryLocalStorageService();
      final cloud = TestCloudSyncService()
        ..beforeFetchLogs = (uid) async {
          throw StateError('Firestore unavailable');
        };
      final repository = DailyDiaryRepository(
        storage,
        cloudSync: cloud,
        uidProvider: () => 'user-1',
      );
      final log = _log('2026-05-07', waterMl: 1000);
      await repository.saveLog(log);

      final loaded = await repository.loadAllLogs(seedIfEmpty: false);

      expect(loaded[log.dateKey]!.waterMl, 1000);
      expect(loaded[log.dateKey]!.isPendingSync, isTrue);
    });

    test(
      'persists pending meals and water across Hive box reopening',
      () async {
        final directory = await Directory.systemTemp.createTemp(
          'nutrivision-diary-hive-test-',
        );
        try {
          Hive.init(directory.path);
          var box = await Hive.openBox<String>('daily_diary_test');
          final repository = DailyDiaryRepository(
            HiveLocalStorageService(box),
            uidProvider: () => null,
          );
          final log = DailyLogEntity(
            dateKey: '2026-05-06',
            items: [
              LoggedMealItemEntity(
                id: 'hive-meal',
                nameAr: 'اختبار',
                slot: MealSlot.lunch,
                weightGrams: 100,
                caloriesPer100g: 125,
                proteinPer100g: 10,
                carbsPer100g: 20,
                fatsPer100g: 5,
                loggedAt: DateTime(2026, 5, 6, 12),
              ),
            ],
            waterMl: 1500,
          );
          await repository.saveLog(log);
          await box.close();

          box = await Hive.openBox<String>('daily_diary_test');
          final reopenedRepository = DailyDiaryRepository(
            HiveLocalStorageService(box),
            uidProvider: () => null,
          );
          final recovered = (await reopenedRepository
              .loadLocalLogs())[log.dateKey]!;

          expect(recovered.items.single.id, 'hive-meal');
          expect(recovered.waterMl, 1500);
          expect(recovered.isPendingSync, isTrue);
        } finally {
          await Hive.close();
          await directory.delete(recursive: true);
        }
      },
    );
  });
}

DailyLogEntity _log(String dateKey, {required int waterMl}) {
  return DailyLogEntity(dateKey: dateKey, items: const [], waterMl: waterMl);
}
