import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/usecases/calculate_tdee_usecase.dart';

class UserProfileRepository {
  const UserProfileRepository({
    required LocalStorageService storage,
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    CalculateTdeeUseCase calculateTdeeUseCase = const CalculateTdeeUseCase(),
  }) : this._(
          storage: storage,
          cloudSync: cloudSync,
          calculateTdeeUseCase: calculateTdeeUseCase,
        );

  const UserProfileRepository._({
    required this._storage,
    required this._cloudSync,
    required this._calculateTdeeUseCase,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final CalculateTdeeUseCase _calculateTdeeUseCase;

  static const String _profileKey = 'user_profile_v1';
  static const String _loggedInKey = 'user_logged_in_v1';
  static const String _uidKey = 'user_uid_v1';

  bool isLoggedIn() => _storage.getString(_loggedInKey) == 'true';

  String? getSavedUid() => _storage.getString(_uidKey);

  Future<void> setSession({required bool loggedIn, String? uid}) async {
    await _storage.setString(_loggedInKey, loggedIn.toString());
    if (uid != null && uid.isNotEmpty) {
      await _storage.setString(_uidKey, uid);
    } else if (!loggedIn) {
      await _storage.remove(_uidKey);
    }
  }

  UserProfileEntity? getSavedProfile() {
    final raw = _storage.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfileEntity.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  Future<UserProfileEntity?> fetchRemoteProfile(String uid) async {
    final remote = await _cloudSync.fetchUserProfile(uid);
    if (remote != null) {
      await _storage.setString(_profileKey, jsonEncode(remote.toJson()));
    }
    return remote;
  }

  Stream<UserProfileEntity?> watchRemoteProfile(String uid) =>
      _cloudSync.watchUserProfile(uid);

  UserProfileEntity createDefaultProfile({
    String name = 'مستخدم NutriVision',
    String email = 'user@nutrivision.app',
  }) {
    return _calculateTdeeUseCase(
      name: name,
      email: email,
      gender: Gender.male,
      age: 23,
      heightCm: 178,
      weightKg: 75,
      targetWeightKg: 82,
      activityLevel: ActivityLevel.active,
      goal: FitnessGoal.bulking,
      onboardingCompleted: false,
    );
  }

  /// Saves [profile] strictly to local Hive storage without overwriting cloud.
  Future<void> saveProfileLocally(UserProfileEntity profile) async {
    await _storage.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> saveProfile(UserProfileEntity profile, {String? uid}) async {
    await saveProfileLocally(profile);
    final targetUid = uid ?? getSavedUid();
    if (targetUid != null && targetUid.isNotEmpty) {
      try {
        await _cloudSync.saveUserProfile(targetUid, profile);
      } catch (e) {
        debugPrint('[UserProfileRepo] saveProfile($targetUid) cloud error: $e');
      }
    }
  }

  static const List<String> _userDataKeys = [
    _profileKey,
    'daily_logs_v1',
    'custom_meals_v1',
    'favorite_foods_v2',
    'weight_history_v1',
  ];

  /// Clears user-scoped cached data (profile, diary logs, custom meals,
  /// favorites, weights) while preserving device preferences (theme & AI quota).
  Future<void> clearSessionUserCache() async {
    for (final key in _userDataKeys) {
      await _storage.remove(key);
    }
  }

  Future<void> logout() async {
    await setSession(loggedIn: false);
    await clearSessionUserCache();
  }

  Future<void> deleteCloudUserData({String? uid}) async {
    final targetUid = uid ?? getSavedUid();
    if (targetUid == null || targetUid.isEmpty) return;
    try {
      await _cloudSync.deleteAllUserData(targetUid);
    } catch (_) {
      // Best-effort cloud purge; continue account deletion.
    }
  }

  Future<void> clearAllLocalUserData() async {
    await clearSessionUserCache();
    for (final key in const [
      _loggedInKey,
      _uidKey,
      'ai_daily_usage_v1',
    ]) {
      await _storage.remove(key);
    }
  }
}
