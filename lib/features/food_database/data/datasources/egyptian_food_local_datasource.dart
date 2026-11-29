import 'dart:convert';

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/food_item_entity.dart';
import 'global_food_catalog.dart';

/// Hybrid Egyptian & fitness food database with Hive + Firestore persistence
/// for user Custom Meals / Recipes (Module 3 - Shahd).
class EgyptianFoodLocalDataSource {
  const EgyptianFoodLocalDataSource(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
  }) : this._(
          storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
        );

  const EgyptianFoodLocalDataSource._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;

  static const String _customMealsKey = 'custom_meals_v1';

  static List<FoodItemEntity> get builtInFoods => GlobalFoodCatalog.items;

  List<FoodItemEntity> getAllFoods() {
    final customMeals = getCustomMeals();
    return [...customMeals, ...builtInFoods];
  }

  List<FoodItemEntity> getCustomMeals() {
    final raw = _storage.getString(_customMealsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (e) => FoodItemEntity.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> saveCustomMeal(FoodItemEntity meal) async {
    final current = getCustomMeals().toList();
    current.insert(0, meal);
    await _storage.setString(
      _customMealsKey,
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveCustomMeal(uid, meal);
      } catch (_) {}
    }
  }
}
