import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/datasources/egyptian_food_local_datasource.dart';
import '../../domain/entities/food_item_entity.dart';

class FoodSearchState extends Equatable {
  const FoodSearchState({
    required this.query,
    required this.selectedCategory,
    required this.results,
    this.isSearching = false,
  });

  final String query;
  final FoodCategory selectedCategory;
  final List<FoodItemEntity> results;
  final bool isSearching;

  FoodSearchState copyWith({
    String? query,
    FoodCategory? selectedCategory,
    List<FoodItemEntity>? results,
    bool? isSearching,
  }) {
    return FoodSearchState(
      query: query ?? this.query,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      results: results ?? this.results,
      isSearching: isSearching ?? this.isSearching,
    );
  }

  @override
  List<Object?> get props => [query, selectedCategory, results, isSearching];
}

class FoodSearchCubit extends Cubit<FoodSearchState> {
  FoodSearchCubit({
    required EgyptianFoodLocalDataSource dataSource,
    Duration debounceDuration = const Duration(milliseconds: 280),
  }) : this._(
          dataSource: dataSource,
          debounceDuration: debounceDuration,
        );

  FoodSearchCubit._({
    required this._dataSource,
    required this._debounceDuration,
  }) : super(
          FoodSearchState(
            query: '',
            selectedCategory: FoodCategory.all,
            results: _dataSource.getAllFoods(),
          ),
        );

  final EgyptianFoodLocalDataSource _dataSource;
  final Duration _debounceDuration;
  Timer? _debounceTimer;

  void onQueryChanged(String query) {
    _debounceTimer?.cancel();
    emit(state.copyWith(query: query, isSearching: true));
    _debounceTimer = Timer(_debounceDuration, () {
      _applyFilters(query: query, category: state.selectedCategory);
    });
  }

  void selectCategory(FoodCategory category) {
    _debounceTimer?.cancel();
    _applyFilters(query: state.query, category: category);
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
    final normalized = query.trim().toLowerCase();
    final all = _dataSource.getAllFoods();

    final filtered = all.where((food) {
      final matchesCategory = switch (category) {
        FoodCategory.all => true,
        FoodCategory.customMeals => food.isCustomMeal,
        _ => food.category == category,
      };
      if (!matchesCategory) return false;
      if (normalized.isEmpty) return true;
      return food.nameAr.toLowerCase().contains(normalized) ||
          (food.nameEn?.toLowerCase().contains(normalized) ?? false);
    }).toList(growable: false);

    emit(
      FoodSearchState(
        query: query,
        selectedCategory: category,
        results: filtered,
        isSearching: false,
      ),
    );
  }

  @override
  Future<void> close() {
    _debounceTimer?.cancel();
    return super.close();
  }
}
