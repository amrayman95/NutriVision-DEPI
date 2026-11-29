import 'dart:convert';

import 'package:flutter/foundation.dart' show debugPrint;

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../food_database/data/datasources/egyptian_food_local_datasource.dart';
import '../../../food_database/domain/entities/food_item_entity.dart';
import '../../domain/entities/smart_swap_entity.dart';

class SmartAlternativesLocalDataSource {
  const SmartAlternativesLocalDataSource(
    LocalStorageService storage, {
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
  }) : this._(
          storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
        );

  const SmartAlternativesLocalDataSource._(
    this._storage, {
    required this._cloudSync,
    required this._uidProvider,
  });

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;

  static const String _favoritesKey = 'favorite_foods_v2';

  List<SmartSwapEntity> getSmartSwaps() {
    final foods = EgyptianFoodLocalDataSource.builtInFoods;
    FoodItemEntity byId(String id) =>
        foods.firstWhere((f) => f.id == id, orElse: () => foods.first);

    return [
      SmartSwapEntity(
        id: 'swap_fries_sweet_potato',
        originalNameAr: 'بطاطس محمرة مقلية',
        originalGrams: 150,
        originalCalories: 468,
        originalProtein: 4.5,
        originalFats: 22.5,
        alternativeFood: byId('eg_sweet_potato'),
        alternativeGrams: 200,
        reasonAr: 'حجم إشباع أكبر مع دهون شبه منعدمة وتوفير أكثر من 280 سعرة.',
      ),
      SmartSwapEntity(
        id: 'swap_fino_taboon',
        originalNameAr: '2 رغيف عيش فينو بالجبنة الرومي',
        originalGrams: 150,
        originalCalories: 495,
        originalProtein: 17.0,
        originalFats: 21.0,
        alternativeFood: byId('eg_taboon_bread'),
        alternativeGrams: 60,
        reasonAr: 'عيش طابونة خفيف وألياف أعلى بسعرات أقل للنصف تقريباً.',
      ),
      SmartSwapEntity(
        id: 'swap_taameya_foul',
        originalNameAr: '4 أقراص طعمية مقلية',
        originalGrams: 100,
        originalCalories: 315,
        originalProtein: 13.0,
        originalFats: 16.0,
        alternativeFood: byId('eg_foul_medames'),
        alternativeGrams: 150,
        reasonAr: 'بديل صحي مشبع غني بالألياف ويقلل دهون القلي الضارة.',
      ),
      SmartSwapEntity(
        id: 'swap_snack_yogurt',
        originalNameAr: 'لوح شوكولاتة بالحليب',
        originalGrams: 65,
        originalCalories: 350,
        originalProtein: 4.5,
        originalFats: 20.0,
        alternativeFood: byId('prot_greek_yogurt'),
        alternativeGrams: 170,
        reasonAr: 'ضعف البروتين تقريباً مع سعرات أقل وإحساس شبع أطول.',
      ),
    ];
  }

  List<FoodItemEntity> getLocalFavorites() {
    final raw = _storage.getString(_favoritesKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map(
            (e) =>
                FoodItemEntity.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<List<FoodItemEntity>> loadFavorites() async {
    final local = getLocalFavorites();
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      final remote = await _cloudSync.fetchFavorites(uid);
      if (remote.isNotEmpty) {
        final mergedById = <String, FoodItemEntity>{
          for (final item in local) item.id: item,
          for (final item in remote) item.id: item,
        };
        final merged = mergedById.values.toList(growable: false);
        await saveFavoritesLocally(merged);
        return merged;
      }
    }
    return local;
  }

  Stream<List<FoodItemEntity>> watchFavorites(String uid) =>
      _cloudSync.watchFavorites(uid);

  Future<void> addFavorite(FoodItemEntity food) async {
    final current = getLocalFavorites();
    final updated = [
      food,
      ...current.where((item) => item.id != food.id),
    ];
    await saveFavoritesLocally(updated);

    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveFavorite(uid, food);
      } catch (e) {
        debugPrint('[SmartAlternatives] saveFavorite($uid, ${food.id}) error: $e');
      }
    }
  }

  Future<void> removeFavorite(String foodId) async {
    final updated = getLocalFavorites()
        .where((item) => item.id != foodId)
        .toList(growable: false);
    await saveFavoritesLocally(updated);

    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.deleteFavorite(uid, foodId);
      } catch (e) {
        debugPrint('[SmartAlternatives] deleteFavorite($uid, $foodId) error: $e');
      }
    }
  }

  Future<void> saveFavoritesLocally(List<FoodItemEntity> favorites) async {
    await _storage.setString(
      _favoritesKey,
      jsonEncode(favorites.map((e) => e.toJson()).toList()),
    );
  }
}
