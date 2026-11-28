import 'dart:math' as math;

import '../entities/user_profile_entity.dart';

/// Computes BMR, TDEE, and daily macro targets using Mifflin-St Jeor equation.
class CalculateTdeeUseCase {
  const CalculateTdeeUseCase();

  UserProfileEntity call({
    required String name,
    required String email,
    required Gender gender,
    required int age,
    required double heightCm,
    required double weightKg,
    required double targetWeightKg,
    required ActivityLevel activityLevel,
    required FitnessGoal goal,
    bool onboardingCompleted = true,
  }) {
    final genderConstant = gender == Gender.male ? 5.0 : -161.0;
    final bmr = (10.0 * weightKg) +
        (6.25 * heightCm) -
        (5.0 * age) +
        genderConstant;

    final tdee = bmr * activityLevel.multiplier;
    final targetCalories =
        math.max(1200.0, tdee + goal.calorieDelta).roundToDouble();

    final proteinPerKg = goal == FitnessGoal.cutting ? 2.2 : 2.0;
    final proteinGrams = (weightKg * proteinPerKg).clamp(60.0, 260.0).roundToDouble();
    final fatsGrams = ((targetCalories * 0.25) / 9.0).roundToDouble();
    final remainingCalsForCarbs =
        targetCalories - (proteinGrams * 4.0) - (fatsGrams * 9.0);
    final carbsGrams = math.max(50.0, remainingCalsForCarbs / 4.0).roundToDouble();
    final waterGoal = (weightKg * 38).round().clamp(2000, 4500);

    return UserProfileEntity(
      name: name,
      email: email,
      gender: gender,
      age: age,
      heightCm: heightCm,
      weightKg: weightKg,
      targetWeightKg: targetWeightKg,
      activityLevel: activityLevel,
      goal: goal,
      bmr: bmr.roundToDouble(),
      tdee: tdee.roundToDouble(),
      targetCalories: targetCalories,
      targetProteinGrams: proteinGrams,
      targetCarbsGrams: carbsGrams,
      targetFatsGrams: fatsGrams,
      dailyWaterGoalMl: waterGoal,
      onboardingCompleted: onboardingCompleted,
    );
  }
}
