import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../food_database/data/datasources/egyptian_food_local_datasource.dart';
import '../../../food_database/domain/entities/food_item_entity.dart';
import '../../domain/entities/smart_swap_entity.dart';

class MealRecommendationState extends Equatable {
  const MealRecommendationState({
    required this.remainingCalories,
    required this.remainingProteinGrams,
    required this.recommendations,
  });

  final double remainingCalories;
  final double remainingProteinGrams;
  final List<MacroFitMealEntity> recommendations;

  @override
  List<Object?> get props =>
      [remainingCalories, remainingProteinGrams, recommendations];
}

/// "What Should I Eat?" Macro-Fit Engine (Module 5 - Mostafa).
/// Dynamically scales food gram portions to close the user's remaining
/// calories & protein budget cleanly.
class MealRecommendationCubit extends Cubit<MealRecommendationState> {
  MealRecommendationCubit()
      : super(
          const MealRecommendationState(
            remainingCalories: 650,
            remainingProteinGrams: 45,
            recommendations: [],
          ),
        ) {
    recalculate(remainingCalories: 650, remainingProteinGrams: 45);
  }

  void recalculate({
    required double remainingCalories,
    required double remainingProteinGrams,
  }) {
    final safeRemCal = remainingCalories.clamp(120.0, 2200.0);
    final safeRemProtein = remainingProteinGrams.clamp(10.0, 180.0);

    final foods = EgyptianFoodLocalDataSource.builtInFoods;
    FoodItemEntity byId(String id) =>
        foods.firstWhere((f) => f.id == id, orElse: () => foods.first);

    // Pick high-protein / balanced candidates when protein deficit is high.
    final highProteinNeed = safeRemProtein >= 25;
    final candidates = [
      if (highProteinNeed)
        (
          id: 'fit_chicken',
          title: 'صدور دجاج مشوية بالوزن المثالي',
          subtitle: 'تقفل احتياج البروتين بسرعة وبأقل دهون',
          food: byId('prot_chicken_breast'),
        ),
      (
        id: 'fit_tuna',
        title: 'تونة مصفاة غنية بالبروتين',
        subtitle: 'سريعة التحضير وسعراتها منخفضة',
        food: byId('prot_tuna'),
      ),
      (
        id: 'fit_qareesh',
        title: 'وجبة جبنة قريش خفيفة',
        subtitle: 'ممتازة للعشاء وبروتين كازين بطيء الامتصاص',
        food: byId('eg_qareesh_cheese'),
      ),
      (
        id: 'fit_yogurt',
        title: 'زبادي يوناني طبيعي',
        subtitle: 'سناك ذكي يوازن البروتين والسعرات',
        food: byId('prot_greek_yogurt'),
      ),
      if (!highProteinNeed)
        (
          id: 'fit_oats',
          title: 'شوفان كامل للطاقة',
          subtitle: 'يسد باقي السعرات بكارب معقد وألياف',
          food: byId('carb_oats'),
        ),
    ];

    final recommendations = candidates.map((c) {
      // Scale grams so calories fit <= remainingCalories while prioritizing remaining protein.
      final byCaloriesGrams = (safeRemCal / c.food.caloriesPer100g) * 100.0;
      final byProteinGrams = c.food.proteinPer100g > 5
          ? (safeRemProtein / c.food.proteinPer100g) * 100.0
          : byCaloriesGrams;
      final optimalGrams =
          ((byCaloriesGrams < byProteinGrams ? byCaloriesGrams : byProteinGrams))
              .clamp(60.0, 350.0)
              .roundToDouble();

      return MacroFitMealEntity(
        id: c.id,
        titleAr: c.title,
        subtitleAr: c.subtitle,
        baseFood: c.food,
        recommendedGrams: optimalGrams,
      );
    }).toList(growable: false);

    emit(
      MealRecommendationState(
        remainingCalories: remainingCalories,
        remainingProteinGrams: remainingProteinGrams,
        recommendations: recommendations,
      ),
    );
  }
}
