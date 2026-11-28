import 'dart:convert';

import '../../../../core/services/local_storage_service.dart';
import '../../../food_database/data/datasources/egyptian_food_local_datasource.dart';
import '../../../food_database/domain/entities/food_item_entity.dart';
import '../../domain/entities/smart_swap_entity.dart';

class SmartAlternativesLocalDataSource {
  const SmartAlternativesLocalDataSource(this._storage);

  final LocalStorageService _storage;

  static const String _favoritesKey = 'favorite_foods_v1';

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
        reasonAr: 'بديل مصري مشبع غني بالألياف ويقلل دهون القلي الضارة.',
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

  List<FoodItemEntity> getDefaultFavorites() {
    final raw = _storage.getString(_favoritesKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map(
              (e) =>
                  FoodItemEntity.fromJson(Map<String, dynamic>.from(e as Map)),
            )
            .toList(growable: false);
      } catch (_) {}
    }

    final foods = EgyptianFoodLocalDataSource.builtInFoods;
    return [
      foods.firstWhere((f) => f.id == 'prot_chicken_breast'),
      foods.firstWhere((f) => f.id == 'eg_foul_medames'),
      foods.firstWhere((f) => f.id == 'eg_qareesh_cheese'),
      foods.firstWhere((f) => f.id == 'carb_oats'),
    ];
  }

  Future<void> saveFavorites(List<FoodItemEntity> favorites) async {
    await _storage.setString(
      _favoritesKey,
      jsonEncode(favorites.map((e) => e.toJson()).toList()),
    );
  }
}
