import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/food_item_entity.dart';
import 'global_food_catalog.dart';

/// Hybrid Egyptian & fitness food database with Hive + Firestore persistence
/// for user Custom Meals / Recipes (Module 3 - Shahd).
class EgyptianFoodLocalDataSource {
  EgyptianFoodLocalDataSource(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
  }) : this._(
          storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
        );

  EgyptianFoodLocalDataSource._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;
  List<FoodItemEntity>? _cachedCustomMeals;

  static const String _customMealsKey = 'custom_meals_v1';

  static List<FoodItemEntity> get builtInFoods => GlobalFoodCatalog.items;

  List<FoodItemEntity> getAllFoods() {
    final customMeals = getCustomMeals();
    if (customMeals.isEmpty) return builtInFoods;
    return [...customMeals, ...builtInFoods];
  }

  List<FoodItemEntity> getCustomMeals() {
    final cached = _cachedCustomMeals;
    if (cached != null) return cached;

    final raw = _storage.getString(_customMealsKey);
    if (raw == null || raw.isEmpty) {
      return _cachedCustomMeals = const [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return _cachedCustomMeals = list
          .map(
            (e) => FoodItemEntity.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return _cachedCustomMeals = const [];
    }
  }

  /// Clears the in-memory custom meals cache so the next read uses Hive/Cloud.
  void invalidateCustomMealsCache() {
    _cachedCustomMeals = null;
  }

  /// Syncs the authenticated user's custom meals from Cloud Firestore.
  Future<List<FoodItemEntity>> syncCustomMealsFromCloud() async {
    invalidateCustomMealsCache();
    final local = getCustomMeals();
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      final remote = await _cloudSync.fetchCustomMeals(uid);
      if (remote.isNotEmpty) {
        final mergedById = <String, FoodItemEntity>{
          for (final item in local) item.id: item,
          for (final item in remote) item.id: item,
        };
        final merged = List<FoodItemEntity>.unmodifiable(mergedById.values);
        _cachedCustomMeals = merged;
        await _storage.setString(
          _customMealsKey,
          jsonEncode(merged.map((e) => e.toJson()).toList()),
        );
        return merged;
      }
    }
    return local;
  }

  Stream<List<FoodItemEntity>> watchCustomMeals(String uid) =>
      _cloudSync.watchCustomMeals(uid);

  Future<void> replaceLocalCustomMeals(List<FoodItemEntity> meals) async {
    final immutable = List<FoodItemEntity>.unmodifiable(meals);
    _cachedCustomMeals = immutable;
    await _storage.setString(
      _customMealsKey,
      jsonEncode(immutable.map((e) => e.toJson()).toList()),
    );
  }

  Future<void> saveCustomMeal(FoodItemEntity meal) async {
    final current = getCustomMeals().toList();
    current.insert(0, meal);
    _cachedCustomMeals = List<FoodItemEntity>.unmodifiable(current);
    await _storage.setString(
      _customMealsKey,
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveCustomMeal(uid, meal);
      } catch (e) {
        debugPrint('[FoodDataSource] saveCustomMeal($uid, ${meal.id}) error: $e');
      }
    }
  }
}
