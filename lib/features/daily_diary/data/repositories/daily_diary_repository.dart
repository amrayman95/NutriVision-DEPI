import 'dart:convert';

import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/daily_log_entity.dart';

/// Offline-first Daily Diary repository using Hive storage with Firestore-ready
/// pending sync tracking (Module 4 - Khlood).
class DailyDiaryRepository {
  const DailyDiaryRepository(this._storage);

  final LocalStorageService _storage;

  static const String _logsMapKey = 'daily_logs_v1';
  static const String _seededKey = 'daily_logs_seeded_v1';

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<Map<String, DailyLogEntity>> loadAllLogs({bool seedIfEmpty = true}) async {
    final raw = _storage.getString(_logsMapKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as Map<String, dynamic>;
        return decoded.map(
          (k, v) => MapEntry(
            k,
            DailyLogEntity.fromJson(Map<String, dynamic>.from(v as Map)),
          ),
        );
      } catch (_) {
        // Fall through to seed
      }
    }

    if (seedIfEmpty && _storage.getString(_seededKey) != 'true') {
      final seeded = _createSeedLogs(DateTime.now());
      await _saveAll(seeded);
      await _storage.setString(_seededKey, 'true');
      return seeded;
    }

    return {};
  }

  Future<DailyLogEntity> getLogForDate(DateTime date) async {
    final key = formatDateKey(date);
    final all = await loadAllLogs();
    return all[key] ?? DailyLogEntity.empty(key);
  }

  Future<void> saveLog(DailyLogEntity log) async {
    final all = await loadAllLogs(seedIfEmpty: false);
    all[log.dateKey] = log;
    await _saveAll(all);
  }

  Future<int> markAllSynced() async {
    final all = await loadAllLogs(seedIfEmpty: false);
    var syncedCount = 0;
    final updated = <String, DailyLogEntity>{};
    for (final entry in all.entries) {
      if (entry.value.isPendingSync) {
        syncedCount++;
        updated[entry.key] = entry.value.copyWith(isPendingSync: false);
      } else {
        updated[entry.key] = entry.value;
      }
    }
    await _saveAll(updated);
    return syncedCount;
  }

  Future<void> _saveAll(Map<String, DailyLogEntity> logs) async {
    final encoded = jsonEncode(
      logs.map((k, v) => MapEntry(k, v.toJson())),
    );
    await _storage.setString(_logsMapKey, encoded);
  }

  Map<String, DailyLogEntity> _createSeedLogs(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final result = <String, DailyLogEntity>{};

    // Seed last 6 days for rich Analytics & Streak visualization
    const pastConfigs = [
      (daysAgo: 6, calFactor: 0.92, water: 2500),
      (daysAgo: 5, calFactor: 1.03, water: 2750),
      (daysAgo: 4, calFactor: 0.95, water: 3000),
      (daysAgo: 3, calFactor: 0.88, water: 2250),
      (daysAgo: 2, calFactor: 1.01, water: 3000),
      (daysAgo: 1, calFactor: 0.97, water: 2750),
    ];

    for (final cfg in pastConfigs) {
      final date = today.subtract(Duration(days: cfg.daysAgo));
      final key = formatDateKey(date);
      result[key] = DailyLogEntity(
        dateKey: key,
        waterMl: cfg.water,
        isPendingSync: false,
        items: [
          LoggedMealItemEntity(
            id: 'seed_${key}_1',
            nameAr: 'شوفان باللبن والموز',
            slot: MealSlot.breakfast,
            weightGrams: 260 * cfg.calFactor,
            caloriesPer100g: 210,
            proteinPer100g: 9.5,
            carbsPer100g: 34.0,
            fatsPer100g: 4.5,
            loggedAt: date.add(const Duration(hours: 9)),
          ),
          LoggedMealItemEntity(
            id: 'seed_${key}_2',
            nameAr: 'صدور دجاج مشوية مع أرز بسمتي',
            slot: MealSlot.lunch,
            weightGrams: 420 * cfg.calFactor,
            caloriesPer100g: 155,
            proteinPer100g: 18.0,
            carbsPer100g: 16.0,
            fatsPer100g: 2.2,
            loggedAt: date.add(const Duration(hours: 15)),
          ),
          LoggedMealItemEntity(
            id: 'seed_${key}_3',
            nameAr: 'فول مدمس مع رغيف طابونة',
            slot: MealSlot.dinner,
            weightGrams: 260 * cfg.calFactor,
            caloriesPer100g: 185,
            proteinPer100g: 8.2,
            carbsPer100g: 27.0,
            fatsPer100g: 3.4,
            loggedAt: date.add(const Duration(hours: 21)),
          ),
        ],
      );
    }

    // Seed today's breakfast + lunch starter
    final todayKey = formatDateKey(today);
    result[todayKey] = DailyLogEntity(
      dateKey: todayKey,
      waterMl: 1250,
      isPendingSync: false,
      items: [
        LoggedMealItemEntity(
          id: 'seed_${todayKey}_b1',
          nameAr: 'فول مدمس بالزيت الحار',
          slot: MealSlot.breakfast,
          weightGrams: 180,
          caloriesPer100g: 138,
          proteinPer100g: 7.6,
          carbsPer100g: 17.5,
          fatsPer100g: 4.2,
          loggedAt: today.add(const Duration(hours: 9)),
        ),
        LoggedMealItemEntity(
          id: 'seed_${todayKey}_b2',
          nameAr: 'رغيف عيش طابونة',
          slot: MealSlot.breakfast,
          weightGrams: 60,
          caloriesPer100g: 270,
          proteinPer100g: 9.0,
          carbsPer100g: 55.0,
          fatsPer100g: 1.5,
          loggedAt: today.add(const Duration(hours: 9)),
        ),
        LoggedMealItemEntity(
          id: 'seed_${todayKey}_b3',
          nameAr: 'بيض مسلوق',
          slot: MealSlot.breakfast,
          weightGrams: 100,
          caloriesPer100g: 155,
          proteinPer100g: 12.6,
          carbsPer100g: 1.1,
          fatsPer100g: 10.6,
          loggedAt: today.add(const Duration(hours: 9)),
        ),
      ],
    );

    return result;
  }
}
