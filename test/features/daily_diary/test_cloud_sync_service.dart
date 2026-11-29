import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/dashboard_analytics/domain/entities/weight_entry_entity.dart';
import 'package:nutrivision/features/food_database/domain/entities/food_item_entity.dart';

class TestCloudSyncService implements CloudSyncService, CloudSyncAvailability {
  final Map<String, DailyLogEntity> remoteLogs = {};
  final List<DailyLogEntity> attemptedLogs = [];
  final List<DailyLogEntity> savedLogs = [];
  Future<Map<String, DailyLogEntity>> Function(String uid)? beforeFetchLogs;
  Future<void> Function(String uid, DailyLogEntity log)? beforeSaveLog;

  @override
  bool isAvailable = true;

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(String uid) async {
    await beforeFetchLogs?.call(uid);
    return Map<String, DailyLogEntity>.from(remoteLogs);
  }

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) async {
    attemptedLogs.add(log);
    await beforeSaveLog?.call(uid, log);
    savedLogs.add(log);
  }

  @override
  Future<UserProfileEntity?> fetchUserProfile(String uid) async => null;

  @override
  Future<void> saveUserProfile(String uid, UserProfileEntity profile) async {}

  @override
  Future<List<FoodItemEntity>> fetchCustomMeals(String uid) async => const [];

  @override
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal) async {}

  @override
  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid) async =>
      const [];

  @override
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry) async {}
}
