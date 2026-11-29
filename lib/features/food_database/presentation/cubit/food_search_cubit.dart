import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../data/datasources/egyptian_food_local_datasource.dart';
import '../../data/datasources/global_food_remote_datasource.dart';
import '../../domain/entities/food_item_entity.dart';

class FoodSearchState extends Equatable {
  const FoodSearchState({
    required this.query,
    required this.selectedCategory,
    required this.results,
    this.remoteResults = const [],
    this.isSearching = false,
    this.isSearchingRemote = false,
    this.isSearchingAi = false,
    this.aiError,
  });

  final String query;
  final FoodCategory selectedCategory;
  final List<FoodItemEntity> results;
  final List<FoodItemEntity> remoteResults;
  final bool isSearching;
  final bool isSearchingRemote;
  final bool isSearchingAi;
  final String? aiError;

  FoodSearchState copyWith({
    String? query,
    FoodCategory? selectedCategory,
    List<FoodItemEntity>? results,
    List<FoodItemEntity>? remoteResults,
    bool? isSearching,
    bool? isSearchingRemote,
    bool? isSearchingAi,
    String? aiError,
    bool clearAiError = false,
  }) {
    return FoodSearchState(
      query: query ?? this.query,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      results: results ?? this.results,
      remoteResults: remoteResults ?? this.remoteResults,
      isSearching: isSearching ?? this.isSearching,
      isSearchingRemote: isSearchingRemote ?? this.isSearchingRemote,
      isSearchingAi: isSearchingAi ?? this.isSearchingAi,
      aiError: clearAiError ? null : (aiError ?? this.aiError),
    );
  }

  @override
  List<Object?> get props => [
        query,
        selectedCategory,
        results.length,
        results,
        remoteResults,
        isSearching,
        isSearchingRemote,
        isSearchingAi,
        aiError,
      ];
}

class FoodSearchCubit extends Cubit<FoodSearchState> {
  FoodSearchCubit({
    required EgyptianFoodLocalDataSource dataSource,
    GlobalFoodRemoteDataSource? remoteDataSource,
    Duration debounceDuration = const Duration(milliseconds: 280),
  }) : this._(
          dataSource: dataSource,
          remoteDataSource: remoteDataSource,
          debounceDuration: debounceDuration,
        );

  FoodSearchCubit._({
    required this._dataSource,
    required this._remoteDataSource,
    required this._debounceDuration,
  }) : super(
          FoodSearchState(
            query: '',
            selectedCategory: FoodCategory.all,
            results: _dataSource.getAllFoods(),
          ),
        );

  final EgyptianFoodLocalDataSource _dataSource;
  final GlobalFoodRemoteDataSource? _remoteDataSource;
  final Duration _debounceDuration;
  final Map<String, ({String ar, String en})> _normalizedIndex = {};
  Timer? _debounceTimer;
  StreamSubscription<List<FoodItemEntity>>? _customMealsSub;
  String? _watchingUid;
  int _searchSeq = 0;

  /// Subscribes to live Cloud Firestore custom meals updates for [uid].
  void startRealtimeSync(String uid) {
    if (uid.isEmpty || _watchingUid == uid) return;
    _customMealsSub?.cancel();
    _watchingUid = uid;
    _customMealsSub = _dataSource.watchCustomMeals(uid).listen(
      (remote) async {
        await _dataSource.replaceLocalCustomMeals(remote);
        if (!isClosed) {
          _applyFilters(query: state.query, category: state.selectedCategory);
        }
      },
      onError: (Object e) {
        debugPrint('[FoodSearchCubit] realtime sync error: $e');
      },
    );
  }

  void stopRealtimeSync() {
    _customMealsSub?.cancel();
    _customMealsSub = null;
    _watchingUid = null;
  }

  ({String ar, String en}) _indexedTerms(FoodItemEntity food) {
    return _normalizedIndex.putIfAbsent(
      food.id,
      () => (
        ar: normalizeArabic(food.nameAr),
        en: (food.nameEn ?? '').toLowerCase(),
      ),
    );
  }

  static String normalizeArabic(String input) {
    return input
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
  }

  void onQueryChanged(String query) {
    _debounceTimer?.cancel();
    _searchSeq++;
    emit(
      state.copyWith(
        query: query,
        isSearching: true,
        clearAiError: true,
        remoteResults: query.trim().length < 2 ? const [] : null,
      ),
    );
    _debounceTimer = Timer(_debounceDuration, () {
      _applyFilters(query: query, category: state.selectedCategory);
      _triggerRemoteSearch(query);
    });
  }

  void selectCategory(FoodCategory category) {
    _debounceTimer?.cancel();
    _applyFilters(query: state.query, category: category);
  }

  Future<void> searchGlobalWithAi() async {
    final trimmed = state.query.trim();
    final remote = _remoteDataSource;
    if (trimmed.length < 2 || remote == null) return;

    final seq = ++_searchSeq;
    emit(state.copyWith(isSearchingAi: true, clearAiError: true));
    try {
      final aiItems = await remote.searchWithAi(trimmed);
      if (isClosed || seq != _searchSeq) return;
      final existingIds = aiItems.map((e) => e.id).toSet();
      final merged = [
        ...aiItems,
        ...state.remoteResults.where((r) => !existingIds.contains(r.id)),
      ];
      emit(
        state.copyWith(
          remoteResults: merged,
          isSearchingAi: false,
          aiError: aiItems.isEmpty
              ? 'لم يتم العثور على نتائج لهذا البحث. جرّب كتابة اسم الأكلة بشكل أوضح.'
              : null,
        ),
      );
    } on AppException catch (e) {
      if (isClosed || seq != _searchSeq) return;
      emit(state.copyWith(isSearchingAi: false, aiError: e.message));
    } catch (_) {
      if (isClosed || seq != _searchSeq) return;
      emit(
        state.copyWith(
          isSearchingAi: false,
          aiError: 'تعذر البحث بالذكاء الاصطناعي حالياً. حاول مرة أخرى.',
        ),
      );
    }
  }

  Future<void> _triggerRemoteSearch(String query) async {
    final trimmed = query.trim();
    final remote = _remoteDataSource;
    if (trimmed.length < 2 || remote == null) {
      if (!isClosed && state.remoteResults.isNotEmpty) {
        emit(state.copyWith(remoteResults: const [], isSearchingRemote: false));
      }
      return;
    }

    final seq = _searchSeq;
    emit(state.copyWith(isSearchingRemote: true));
    final items = await remote.searchOpenFoodFacts(trimmed);
    if (isClosed || seq != _searchSeq) return;
    emit(
      state.copyWith(
        remoteResults: items,
        isSearchingRemote: false,
      ),
    );
  }

  Future<FoodItemEntity> saveCustomMeal({
    required String nameAr,
    required List<({FoodItemEntity food, double grams})> components,
  }) async {
    final totalGrams = components.fold<double>(0.0, (s, c) => s + c.grams);
    final safeTotalGrams = totalGrams <= 0 ? 100.0 : totalGrams;
    final factor = 100.0 / safeTotalGrams;

    double totalCals = 0;
    double totalProtein = 0;
    double totalCarbs = 0;
    double totalFats = 0;
    double totalFiber = 0;
    final summaryParts = <String>[];

    for (final comp in components) {
      final ratio = comp.grams / 100.0;
      totalCals += comp.food.caloriesPer100g * ratio;
      totalProtein += comp.food.proteinPer100g * ratio;
      totalCarbs += comp.food.carbsPer100g * ratio;
      totalFats += comp.food.fatsPer100g * ratio;
      totalFiber += comp.food.fiberPer100g * ratio;
      summaryParts.add('${comp.grams.round()} جم ${comp.food.nameAr}');
    }

    final customMeal = FoodItemEntity(
      id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
      nameAr: nameAr.trim(),
      category: FoodCategory.customMeals,
      caloriesPer100g: (totalCals * factor),
      proteinPer100g: (totalProtein * factor),
      carbsPer100g: (totalCarbs * factor),
      fatsPer100g: (totalFats * factor),
      fiberPer100g: (totalFiber * factor),
      isCustomMeal: true,
      ingredientsSummary: summaryParts.join(' + '),
      availableUnits: [
        PortionUnit(
          labelAr: 'الوجبة كاملة (${safeTotalGrams.round()} جم)',
          gramsPerUnit: safeTotalGrams,
        ),
        const PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
      ],
    );

    await _dataSource.saveCustomMeal(customMeal);
    _applyFilters(query: state.query, category: state.selectedCategory);
    return customMeal;
  }

  void _applyFilters({
    required String query,
    required FoodCategory category,
  }) {
    final normalized = normalizeArabic(query);
    final all = _dataSource.getAllFoods();

    final List<FoodItemEntity> filtered;
    if (normalized.isEmpty) {
      filtered = all.where((food) {
        return switch (category) {
          FoodCategory.all => true,
          FoodCategory.customMeals => food.isCustomMeal,
          _ => food.category == category,
        };
      }).toList(growable: false);
    } else {
      final prefixMatches = <FoodItemEntity>[];
      final substringMatches = <FoodItemEntity>[];
      for (final food in all) {
        final matchesCategory = switch (category) {
          FoodCategory.all => true,
          FoodCategory.customMeals => food.isCustomMeal,
          _ => food.category == category,
        };
        if (!matchesCategory) continue;

        final terms = _indexedTerms(food);
        if (terms.ar.startsWith(normalized) || terms.en.startsWith(normalized)) {
          prefixMatches.add(food);
        } else if (terms.ar.contains(normalized) ||
            terms.en.contains(normalized)) {
          substringMatches.add(food);
        }
      }
      filtered = List<FoodItemEntity>.unmodifiable([
        ...prefixMatches,
        ...substringMatches,
      ]);
    }

    emit(
      state.copyWith(
        query: query,
        selectedCategory: category,
        results: filtered,
        isSearching: false,
      ),
    );
  }

  Future<void> reloadForCurrentUser() async {
    await _dataSource.syncCustomMealsFromCloud();
    if (isClosed) return;
    _applyFilters(query: state.query, category: state.selectedCategory);
  }

  void resetForSignedOutUser() {
    stopRealtimeSync();
    _debounceTimer?.cancel();
    _searchSeq++;
    _dataSource.invalidateCustomMealsCache();
    final all = _dataSource.getAllFoods();
    emit(
      FoodSearchState(
        query: '',
        selectedCategory: FoodCategory.all,
        results: all,
      ),
    );
  }

  @override
  Future<void> close() {
    stopRealtimeSync();
    _debounceTimer?.cancel();
    return super.close();
  }
}
