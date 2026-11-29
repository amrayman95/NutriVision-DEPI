import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show debugPrint;

import '../../features/auth_tdee/domain/entities/user_profile_entity.dart';
import '../../features/daily_diary/domain/entities/daily_log_entity.dart';
import '../../features/dashboard_analytics/domain/entities/weight_entry_entity.dart';
import '../../features/food_database/domain/entities/food_item_entity.dart';

/// Cloud synchronization contract for user profiles, daily logs, custom meals,
/// and weight entries.
abstract interface class CloudSyncService {
  Future<UserProfileEntity?> fetchUserProfile(String uid);
  Future<void> saveUserProfile(String uid, UserProfileEntity profile);

  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  });
  Future<void> saveDailyLog(String uid, DailyLogEntity log);

  Future<List<FoodItemEntity>> fetchCustomMeals(String uid);
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal);

  Future<List<FoodItemEntity>> fetchFavorites(String uid);
  Future<void> saveFavorite(String uid, FoodItemEntity food);
  Future<void> deleteFavorite(String uid, String foodId);

  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid);
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry);

  Future<void> deleteAllUserData(String uid);
}

/// Real Cloud Firestore implementation under `users/{uid}/...` in `depi-6bb94`.
class FirestoreCloudSyncService implements CloudSyncService {
  FirestoreCloudSyncService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  Future<DocumentSnapshot<Map<String, dynamic>>> _getDocServerFirst(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    try {
      return await ref
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('[FirestoreSync] server doc read fallback to cache: $e');
      return ref.get();
    }
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _getQueryServerFirst(
    Query<Map<String, dynamic>> query,
  ) async {
    try {
      return await query
          .get(const GetOptions(source: Source.server))
          .timeout(const Duration(seconds: 10));
    } catch (e) {
      debugPrint('[FirestoreSync] server query read fallback to cache: $e');
      return query.get();
    }
  }

  @override
  Future<UserProfileEntity?> fetchUserProfile(String uid) async {
    try {
      final snap = await _getDocServerFirst(_userDoc(uid));
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return UserProfileEntity.fromJson(data);
    } catch (e) {
      debugPrint('[FirestoreSync] fetchUserProfile($uid) error: $e');
      return null;
    }
  }

  @override
  Future<void> saveUserProfile(String uid, UserProfileEntity profile) async {
    await _userDoc(uid).set(
      {
        ...profile.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) async {
    try {
      final safeLimit = recentDaysLimit.clamp(1, 365);
      final query = _userDoc(uid)
          .collection('daily_logs')
          .orderBy(FieldPath.documentId, descending: true)
          .limit(safeLimit);
      final snapshot = await _getQueryServerFirst(query);
      final logs = <String, DailyLogEntity>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final parsed = DailyLogEntity.fromJson({
          ...data,
          'dateKey': data['dateKey'] ?? doc.id,
        });
        logs[parsed.dateKey] = parsed.copyWith(isPendingSync: false);
      }
      return logs;
    } catch (e) {
      debugPrint('[FirestoreSync] fetchDailyLogs($uid) error: $e');
      return const {};
    }
  }

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) async {
    await _userDoc(uid).collection('daily_logs').doc(log.dateKey).set(
      {
        ...log.copyWith(isPendingSync: false).toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<List<FoodItemEntity>> fetchCustomMeals(String uid) async {
    try {
      final snapshot =
          await _getQueryServerFirst(_userDoc(uid).collection('custom_meals'));
      return snapshot.docs
          .map((doc) => FoodItemEntity.fromJson(doc.data()))
          .toList(growable: false);
    } catch (e) {
      debugPrint('[FirestoreSync] fetchCustomMeals($uid) error: $e');
      return const [];
    }
  }

  @override
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal) async {
    await _userDoc(uid).collection('custom_meals').doc(meal.id).set(
      {
        ...meal.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<List<FoodItemEntity>> fetchFavorites(String uid) async {
    try {
      final snapshot =
          await _getQueryServerFirst(_userDoc(uid).collection('favorites'));
      return snapshot.docs
          .map((doc) => FoodItemEntity.fromJson(doc.data()))
          .toList(growable: false);
    } catch (e) {
      debugPrint('[FirestoreSync] fetchFavorites($uid) error: $e');
      return const [];
    }
  }

  @override
  Future<void> saveFavorite(String uid, FoodItemEntity food) async {
    await _userDoc(uid).collection('favorites').doc(food.id).set(
      {
        ...food.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteFavorite(String uid, String foodId) async {
    await _userDoc(uid).collection('favorites').doc(foodId).delete();
  }

  @override
  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid) async {
    try {
      final snapshot = await _getQueryServerFirst(
        _userDoc(uid).collection('weight_entries'),
      );
      final entries = snapshot.docs
          .map((doc) => WeightEntryEntity.fromJson(doc.data()))
          .toList();
      entries.sort((a, b) => a.date.compareTo(b.date));
      return entries;
    } catch (e) {
      debugPrint('[FirestoreSync] fetchWeightEntries($uid) error: $e');
      return const [];
    }
  }

  @override
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry) async {
    await _userDoc(uid).collection('weight_entries').doc(entry.id).set(
      {
        ...entry.toJson(),
        'updatedAt': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );
  }

  @override
  Future<void> deleteAllUserData(String uid) async {
    const subcollections = [
      'daily_logs',
      'custom_meals',
      'favorites',
      'weight_entries',
    ];
    for (final name in subcollections) {
      final snap = await _userDoc(uid).collection(name).get();
      if (snap.docs.isEmpty) continue;
      final batch = _firestore.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }
    await _userDoc(uid).delete();
  }
}

/// No-op sync service used in tests or offline desktop environments.
class NoOpCloudSyncService implements CloudSyncService {
  const NoOpCloudSyncService();

  @override
  Future<void> deleteAllUserData(String uid) async {}

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) async =>
      const {};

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
}
