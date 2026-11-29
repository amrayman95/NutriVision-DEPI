import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/daily_log_entity.dart';

/// Offline-first Daily Diary repository using Hive storage + Cloud Firestore
/// sync under `users/{uid}/daily_logs/{dateKey}`.
class DailyDiaryRepository {
  DailyDiaryRepository(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
    Duration remoteSyncTtl = const Duration(minutes: 5),
    DateTime Function()? nowProvider,
  }) : this._(
          storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
          remoteSyncTtl: remoteSyncTtl,
          nowProvider: nowProvider,
        );

  DailyDiaryRepository._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
    required this._remoteSyncTtl,
    required this._nowProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;
  final Duration _remoteSyncTtl;
  final DateTime Function()? _nowProvider;

  String? _lastSyncedUid;
  DateTime? _lastRemoteSyncAt;

  static const String _logsMapKey = 'daily_logs_v1';
  static const String _seedCleanupKey = 'daily_logs_seed_cleanup_v2';

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Clears in-memory sync state when signing out or switching accounts.
  void resetCache() {
    _lastSyncedUid = null;
    _lastRemoteSyncAt = null;
  }

  Stream<Map<String, DailyLogEntity>> watchRemoteLogs(String uid) =>
      _cloudSync.watchDailyLogs(uid);

  /// Merges a live remote snapshot into Hive while keeping any local
  /// unsynced edits (`isPendingSync: true`) intact until uploaded.
  Future<Map<String, DailyLogEntity>> applyRemoteSnapshot(
    String uid,
    Map<String, DailyLogEntity> remoteLogs,
  ) async {
    final accountChanged = _lastSyncedUid != null && _lastSyncedUid != uid;
    final baseLogs =
        accountChanged ? <String, DailyLogEntity>{} : _readLocalLogs();

    final merged = <String, DailyLogEntity>{};
    for (final entry in baseLogs.entries) {
      if (entry.value.isPendingSync || !remoteLogs.containsKey(entry.key)) {
        merged[entry.key] = entry.value;
      }
    }
    for (final entry in remoteLogs.entries) {
      final local = baseLogs[entry.key];
      if (local != null && local.isPendingSync) {
        merged[entry.key] = local;
      } else {
        merged[entry.key] = entry.value;
      }
    }

    _lastSyncedUid = uid;
    _lastRemoteSyncAt = _nowProvider?.call() ?? DateTime.now();
    await _saveAll(merged);
    return merged;
  }

  Future<Map<String, DailyLogEntity>> loadAllLogs({
    bool seedIfEmpty = false,
    bool forceRemoteSync = false,
  }) async {
    var localLogs = _readLocalLogs();

    // One-time cleanup removing legacy demo/seeded meals from earlier builds
    // while keeping every genuine user-logged meal intact.
    if (_storage.getString(_seedCleanupKey) != 'true') {
      final cleaned = <String, DailyLogEntity>{};
      var changed = false;
      for (final entry in localLogs.entries) {
        final realItems = entry.value.items
            .where((item) => !item.id.startsWith('seed_'))
            .toList(growable: false);
        final removedSeed = realItems.length != entry.value.items.length;
        if (removedSeed) {
          changed = true;
        }
        if (realItems.isNotEmpty || (!removedSeed && entry.value.waterMl > 0)) {
          cleaned[entry.key] = entry.value.copyWith(items: realItems);
        }
      }
      if (changed) {
        localLogs = cleaned;
        await _saveAll(localLogs);
      }
      await _storage.setString(_seedCleanupKey, 'true');
    }

    // Merge recent remote Firestore logs only when sync TTL has elapsed or forced.
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      final accountChanged = _lastSyncedUid != null && _lastSyncedUid != uid;
      if (accountChanged) {
        localLogs = {};
        await _saveAll(localLogs);
      }

      final now = _nowProvider?.call() ?? DateTime.now();
      final shouldSync = forceRemoteSync ||
          _lastSyncedUid != uid ||
          _lastRemoteSyncAt == null ||
          now.difference(_lastRemoteSyncAt!) >= _remoteSyncTtl;

      if (shouldSync) {
        final remoteLogs = await _cloudSync.fetchDailyLogs(uid);
        _lastSyncedUid = uid;
        if (remoteLogs.isNotEmpty) {
          _lastRemoteSyncAt = now;
          localLogs = {
            ...localLogs,
            ...remoteLogs,
          };
          await _saveAll(localLogs);
        }
      }
    }

    return localLogs;
  }

  Map<String, DailyLogEntity> _readLocalLogs() {
    final raw = _storage.getString(_logsMapKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (k, v) => MapEntry(
          k,
          DailyLogEntity.fromJson(Map<String, dynamic>.from(v as Map)),
        ),
      );
    } catch (_) {
      return {};
    }
  }

  Future<DailyLogEntity> getLogForDate(DateTime date) async {
    final key = formatDateKey(date);
    final all = await loadAllLogs();
    return all[key] ?? DailyLogEntity.empty(key);
  }

  Future<bool> saveLog(DailyLogEntity log) async {
    final all = _readLocalLogs();
    all[log.dateKey] = log;
    await _saveAll(all);

    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveDailyLog(uid, log);
        final latest = _readLocalLogs();
        if (latest[log.dateKey] == log) {
          latest[log.dateKey] = log.copyWith(isPendingSync: false);
          await _saveAll(latest);
        }
        return true;
      } catch (e) {
        debugPrint('[DailyDiaryRepo] saveLog($uid, ${log.dateKey}) error: $e');
        return false;
      }
    }
    return false;
  }

  Future<int> markAllSynced() async {
    final all = _readLocalLogs();
    final uid = _uidProvider?.call();
    var syncedCount = 0;
    final updated = <String, DailyLogEntity>{};

    for (final entry in all.entries) {
      if (entry.value.isPendingSync) {
        if (uid != null && uid.isNotEmpty) {
          try {
            await _cloudSync.saveDailyLog(uid, entry.value);
            syncedCount++;
            updated[entry.key] = entry.value.copyWith(isPendingSync: false);
          } catch (e) {
            debugPrint(
              '[DailyDiaryRepo] markAllSynced($uid, ${entry.key}) error: $e',
            );
            updated[entry.key] = entry.value;
          }
        } else {
          syncedCount++;
          updated[entry.key] = entry.value.copyWith(isPendingSync: false);
        }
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
}
