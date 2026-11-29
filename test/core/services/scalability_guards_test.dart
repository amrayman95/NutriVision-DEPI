import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/errors/exceptions.dart';
import 'package:nutrivision/core/services/ai_usage_quota_service.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/ai_scanner/data/datasources/firebase_ai_vision_remote_datasource.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/dashboard_analytics/domain/entities/weight_entry_entity.dart';
import 'package:nutrivision/features/food_database/data/datasources/global_food_remote_datasource.dart';
import 'package:nutrivision/features/food_database/domain/entities/food_item_entity.dart';

class _RecordingCloudSync implements CloudSyncService {
  int fetchDailyLogsCalls = 0;
  String? lastUid;
  int? lastRecentDaysLimit;

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) async {
    fetchDailyLogsCalls++;
    lastUid = uid;
    lastRecentDaysLimit = recentDaysLimit;
    return {
      '2026-11-29': DailyLogEntity.empty('2026-11-29').copyWith(waterMl: 500),
    };
  }

  @override
  Future<List<FoodItemEntity>> fetchCustomMeals(String uid) async => const [];

  @override
  Future<List<FoodItemEntity>> fetchFavorites(String uid) async => const [];

  @override
  Future<UserProfileEntity?> fetchUserProfile(String uid) async => null;

  @override
  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid) async =>
      const [];

  @override
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal) async {}

  @override
  Future<void> deleteFavorite(String uid, String foodId) async {}

  @override
  Future<void> saveFavorite(String uid, FoodItemEntity food) async {}

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) async {}

  @override
  Future<void> saveUserProfile(String uid, UserProfileEntity profile) async {}

  @override
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry) async {}

  @override
  Future<void> deleteAllUserData(String uid) async {}

  @override
  Stream<List<FoodItemEntity>> watchCustomMeals(String uid) =>
      const Stream.empty();

  @override
  Stream<Map<String, DailyLogEntity>> watchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) =>
      const Stream.empty();

  @override
  Stream<List<FoodItemEntity>> watchFavorites(String uid) =>
      const Stream.empty();

  @override
  Stream<UserProfileEntity?> watchUserProfile(String uid) =>
      const Stream.empty();

  @override
  Stream<List<WeightEntryEntity>> watchWeightEntries(String uid) =>
      const Stream.empty();
}

void main() {
  group('Scalability Guards: AI Quota & Firestore Sync Throttling', () {
    test(
        'AiUsageQuotaService enforces daily cap and resets on the next calendar day',
        () async {
      final storage = InMemoryLocalStorageService();
      var now = DateTime(2026, 11, 29, 10, 0);
      final quota = AiUsageQuotaService(
        storage,
        maxDailyRequests: 2,
        nowProvider: () => now,
      );

      expect(quota.usedToday, 0);
      expect(quota.remainingToday, 2);
      expect(quota.hasQuotaRemaining, isTrue);

      quota.ensureQuotaAvailable();
      await quota.consumeOne();
      expect(quota.usedToday, 1);
      expect(quota.remainingToday, 1);

      quota.ensureQuotaAvailable();
      await quota.consumeOne();
      expect(quota.usedToday, 2);
      expect(quota.remainingToday, 0);
      expect(quota.hasQuotaRemaining, isFalse);
      expect(() => quota.ensureQuotaAvailable(), throwsA(isA<ServerException>()));

      // Next calendar day resets automatically
      now = DateTime(2026, 11, 30, 8, 0);
      expect(quota.usedToday, 0);
      expect(quota.remainingToday, 2);
      expect(quota.hasQuotaRemaining, isTrue);
      quota.ensureQuotaAvailable();
    });

    test(
        'Vision AI and AI Food Search consume quota only on success and block when exhausted',
        () async {
      final storage = InMemoryLocalStorageService();
      final quota = AiUsageQuotaService(storage, maxDailyRequests: 2);

      // Failed AI search (empty response) must NOT consume quota
      final failingFoodSearch = GlobalFoodRemoteDataSourceImpl(
        dio: Dio(),
        quotaService: quota,
        generateJsonOverride: (_) async => '',
      );
      await expectLater(
        failingFoodSearch.searchWithAi('سوشي'),
        throwsA(isA<ServerException>()),
      );
      expect(quota.usedToday, 0);

      // Successful Vision AI scan consumes 1
      final vision = FirebaseAiVisionRemoteDataSource(
        quotaService: quota,
        generateJsonOverride: (_) async => '''
{
  "is_food": true,
  "meal_name_ar": "طبق أرز ودجاج",
  "ingredients": [
    {
      "name_ar": "صدور دجاج",
      "name_en": "Chicken Breast",
      "estimated_grams": 150,
      "calories_per_100g": 165,
      "protein_per_100g": 31,
      "carbs_per_100g": 0,
      "fats_per_100g": 3.6
    }
  ]
}
''',
      );
      await vision.analyzeMealImage(Uint8List.fromList([1, 2, 3]));
      expect(quota.usedToday, 1);

      // Successful AI Food Search consumes 2nd (and final) slot
      final foodSearch = GlobalFoodRemoteDataSourceImpl(
        dio: Dio(),
        quotaService: quota,
        generateJsonOverride: (_) async => '''
{
  "foods": [
    {
      "name_ar": "تاكو مكسيكي",
      "name_en": "Beef Taco",
      "calories_per_100g": 226,
      "protein_per_100g": 12,
      "carbs_per_100g": 19.5,
      "fats_per_100g": 11
    }
  ]
}
''',
      );
      await foodSearch.searchWithAi('تاكو');
      expect(quota.usedToday, 2);

      // 3rd request on either surface is blocked cleanly
      await expectLater(
        vision.analyzeMealImage(Uint8List.fromList([1, 2, 3])),
        throwsA(isA<ServerException>()),
      );
      await expectLater(
        foodSearch.searchWithAi('بيتزا'),
        throwsA(isA<ServerException>()),
      );
    });

    test(
        'DailyDiaryRepository throttles remote Firestore sync by TTL, UID changes, and forceRemoteSync',
        () async {
      final storage = InMemoryLocalStorageService();
      final sync = _RecordingCloudSync();
      var currentUid = 'user_1';
      var now = DateTime(2026, 11, 29, 10, 0);

      final repo = DailyDiaryRepository(
        storage,
        cloudSync: sync,
        uidProvider: () => currentUid,
        remoteSyncTtl: const Duration(minutes: 5),
        nowProvider: () => now,
      );

      // First load syncs remotely with 30-day window
      await repo.loadAllLogs();
      expect(sync.fetchDailyLogsCalls, 1);
      expect(sync.lastUid, 'user_1');
      expect(sync.lastRecentDaysLimit, 30);

      // Subsequent loads within 5 minutes use Hive cache without hitting Firestore
      now = now.add(const Duration(minutes: 2));
      await repo.loadAllLogs();
      await repo.loadAllLogs();
      expect(sync.fetchDailyLogsCalls, 1);

      // forceRemoteSync bypasses TTL
      await repo.loadAllLogs(forceRemoteSync: true);
      expect(sync.fetchDailyLogsCalls, 2);

      // After TTL expires, next load refreshes remotely
      now = now.add(const Duration(minutes: 6));
      await repo.loadAllLogs();
      expect(sync.fetchDailyLogsCalls, 3);

      // Switching UID triggers immediate sync for the new user
      currentUid = 'user_2';
      await repo.loadAllLogs();
      expect(sync.fetchDailyLogsCalls, 4);
      expect(sync.lastUid, 'user_2');
    });
  });
}
