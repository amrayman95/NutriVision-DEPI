import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint, debugPrintStack;

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/daily_log_entity.dart';

class DailyLogSyncSummary {
  const DailyLogSyncSummary({
    required this.pendingCount,
    required this.syncedCount,
    required this.failedCount,
    required this.isAuthenticated,
    required this.isCloudSyncAvailable,
  });

  final int pendingCount;
  final int syncedCount;
  final int failedCount;
  final bool isAuthenticated;
  final bool isCloudSyncAvailable;

  bool get shouldRetry =>
      pendingCount > 0 && isAuthenticated && isCloudSyncAvailable;
}

/// Offline-first Daily Diary repository using Hive storage + Cloud Firestore
/// sync under `users/{uid}/daily_logs/{dateKey}`.
class DailyDiaryRepository {
  DailyDiaryRepository(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
  }) : this._(storage, cloudSync: cloudSync, uidProvider: uidProvider);

  DailyDiaryRepository._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;

  static const String _logsMapKey = 'daily_logs_v1';
  static const String _seededKey = 'daily_logs_seeded_v1';
  Future<void> _writeQueue = Future<void>.value();
  Future<DailyLogSyncSummary>? _syncInFlight;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  Future<Map<String, DailyLogEntity>> loadAllLogs({
    bool seedIfEmpty = true,
  }) async {
    final remoteLogs = <String, DailyLogEntity>{};
    final uid = _uidProvider?.call();
    final cloudAvailable = _isCloudSyncAvailable;
    if (uid != null && uid.isNotEmpty && cloudAvailable) {
      try {
        remoteLogs.addAll(await _cloudSync.fetchDailyLogs(uid));
      } catch (error, stackTrace) {
        _logSyncError('fetch', error, stackTrace);
      }
    }

    return _withLocalWrite(() async {
      final localLogs = _readLocalLogs();
      final merged = Map<String, DailyLogEntity>.from(remoteLogs);

      for (final entry in localLogs.entries) {
        if (entry.value.isPendingSync || !merged.containsKey(entry.key)) {
          merged[entry.key] = entry.value;
        }
      }

      if (merged.isNotEmpty) {
        if (remoteLogs.isNotEmpty) {
          await _saveAll(merged);
        }
        return merged;
      }

      if (seedIfEmpty && _storage.getString(_seededKey) != 'true') {
        final seeded = _createSeedLogs(DateTime.now());
        await _saveAll(seeded);
        await _storage.setString(_seededKey, 'true');
        return seeded;
      }

      return <String, DailyLogEntity>{};
    });
  }

  Map<String, DailyLogEntity> _readLocalLogs() {
    final raw = _storage.getString(_logsMapKey);
    if (raw == null || raw.isEmpty) return {};
    final decoded = jsonDecode(raw) as Map<String, dynamic>;
    return decoded.map(
      (k, v) => MapEntry(
        k,
        DailyLogEntity.fromJson(Map<String, dynamic>.from(v as Map)),
      ),
    );
  }

  Future<Map<String, DailyLogEntity>> loadLocalLogs() {
    return _withLocalWrite(
      () async => Map<String, DailyLogEntity>.from(_readLocalLogs()),
    );
  }

  Future<DailyLogEntity> getLogForDate(DateTime date) async {
    final key = formatDateKey(date);
    final all = await loadAllLogs();
    return all[key] ?? DailyLogEntity.empty(key);
  }

  Future<void> saveLog(DailyLogEntity log) async {
    await _withLocalWrite(() async {
      final all = _readLocalLogs();
      all[log.dateKey] = log.copyWith(isPendingSync: true);
      await _saveAll(all);
    });
  }

  Future<DailyLogSyncSummary> syncPendingLogs() {
    final inFlight = _syncInFlight;
    if (inFlight != null) return inFlight;

    late final Future<DailyLogSyncSummary> operation;
    operation = _syncPendingLogs().whenComplete(() {
      if (identical(_syncInFlight, operation)) {
        _syncInFlight = null;
      }
    });
    _syncInFlight = operation;
    return operation;
  }

  Future<DailyLogSyncSummary> _syncPendingLogs() async {
    final uid = _uidProvider?.call();
    final available = _isCloudSyncAvailable;
    final localLogs = await loadLocalLogs();
    final pending = localLogs.values
        .where((log) => log.isPendingSync)
        .toList(growable: false);

    if (pending.isEmpty || uid == null || uid.isEmpty || !available) {
      return DailyLogSyncSummary(
        pendingCount: pending.length,
        syncedCount: 0,
        failedCount: 0,
        isAuthenticated: uid != null && uid.isNotEmpty,
        isCloudSyncAvailable: available,
      );
    }

    var syncedCount = 0;
    var failedCount = 0;
    for (final log in pending) {
      try {
        await _cloudSync.saveDailyLog(uid, log.copyWith(isPendingSync: false));
        final markedSynced = await _markSyncedIfUnchanged(log);
        if (markedSynced) syncedCount++;
      } catch (error, stackTrace) {
        failedCount++;
        _logSyncError('sync ${log.dateKey}', error, stackTrace);
      }
    }

    final latestLogs = await loadLocalLogs();
    return DailyLogSyncSummary(
      pendingCount: latestLogs.values.where((log) => log.isPendingSync).length,
      syncedCount: syncedCount,
      failedCount: failedCount,
      isAuthenticated: true,
      isCloudSyncAvailable: true,
    );
  }

  Future<bool> _markSyncedIfUnchanged(DailyLogEntity uploadedLog) {
    return _withLocalWrite(() async {
      final all = _readLocalLogs();
      final current = all[uploadedLog.dateKey];
      if (current == null ||
          !current.isPendingSync ||
          !_hasSameData(current, uploadedLog)) {
        return false;
      }
      all[uploadedLog.dateKey] = current.copyWith(isPendingSync: false);
      await _saveAll(all);
      return true;
    });
  }

  bool _hasSameData(DailyLogEntity first, DailyLogEntity second) =>
      first.copyWith(isPendingSync: false) ==
      second.copyWith(isPendingSync: false);

  bool get _isCloudSyncAvailable {
    final cloudSync = _cloudSync;
    if (cloudSync is CloudSyncAvailability) {
      return (cloudSync as CloudSyncAvailability).isAvailable;
    }
    return true;
  }

  Future<T> _withLocalWrite<T>(Future<T> Function() action) {
    final completer = Completer<T>();
    _writeQueue = _writeQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });
    return completer.future;
  }

  void _logSyncError(String operation, Object error, StackTrace stackTrace) {
    debugPrint('Daily diary sync $operation failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }

  Future<void> _saveAll(Map<String, DailyLogEntity> logs) async {
    final encoded = jsonEncode(logs.map((k, v) => MapEntry(k, v.toJson())));
    await _storage.setString(_logsMapKey, encoded);
  }

  Map<String, DailyLogEntity> _createSeedLogs(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final result = <String, DailyLogEntity>{};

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
