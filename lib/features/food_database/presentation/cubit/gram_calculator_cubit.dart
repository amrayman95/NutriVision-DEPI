import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/food_item_entity.dart';

class GramCalculatorState extends Equatable {
  const GramCalculatorState({
    required this.food,
    required this.selectedUnit,
    required this.quantity,
  });

  final FoodItemEntity food;
  final PortionUnit selectedUnit;
  final double quantity;

  double get totalGrams => (quantity * selectedUnit.gramsPerUnit).clamp(0.0, 5000.0);
  double get calories => (food.caloriesPer100g * totalGrams) / 100.0;
  double get proteinGrams => (food.proteinPer100g * totalGrams) / 100.0;
  double get carbsGrams => (food.carbsPer100g * totalGrams) / 100.0;
  double get fatsGrams => (food.fatsPer100g * totalGrams) / 100.0;
  double get fiberGrams => (food.fiberPer100g * totalGrams) / 100.0;

  GramCalculatorState copyWith({
    PortionUnit? selectedUnit,
    double? quantity,
  }) {
    return GramCalculatorState(
      food: food,
      selectedUnit: selectedUnit ?? this.selectedUnit,
      quantity: quantity ?? this.quantity,
    );
  }

  @override
  List<Object?> get props => [food, selectedUnit, quantity];
}

/// Real-time gram & local unit calculator Cubit (Module 3 - Shahd).
class GramCalculatorCubit extends Cubit<GramCalculatorState> {
  GramCalculatorCubit(FoodItemEntity food, {double? initialGrams})
      : super(
          _initialState(food, initialGrams: initialGrams),
        );

  static GramCalculatorState _initialState(
    FoodItemEntity food, {
    double? initialGrams,
  }) {
    if (initialGrams != null && initialGrams > 0) {
      final gramUnit = food.availableUnits.firstWhere(
        (u) => u.gramsPerUnit == 1,
        orElse: () => const PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
      );
      return GramCalculatorState(
        food: food,
        selectedUnit: gramUnit,
        quantity: initialGrams.clamp(1.0, 5000.0),
      );
    }
    return GramCalculatorState(
      food: food,
      selectedUnit: food.availableUnits.first,
      quantity: food.availableUnits.first.gramsPerUnit == 1 ? 100.0 : 1.0,
    );
  }

  void selectUnit(PortionUnit unit) {
    final defaultQty = unit.gramsPerUnit == 1 ? 100.0 : 1.0;
    emit(state.copyWith(selectedUnit: unit, quantity: defaultQty));
  }

  void updateQuantity(double quantity) {
    emit(state.copyWith(quantity: quantity.clamp(0.0, 2000.0)));
  }

  void setTotalGramsDirectly(double grams) {
    final clamped = grams.clamp(0.0, 5000.0);
    final gramUnit = state.food.availableUnits.firstWhere(
      (u) => u.gramsPerUnit == 1,
      orElse: () => const PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
    );
    emit(state.copyWith(selectedUnit: gramUnit, quantity: clamped));
  }
}
