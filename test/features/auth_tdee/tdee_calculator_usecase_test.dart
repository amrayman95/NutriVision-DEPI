import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/auth_tdee/domain/usecases/calculate_tdee_usecase.dart';

void main() {
  const useCase = CalculateTdeeUseCase();

  group('CalculateTdeeUseCase (Mifflin-St Jeor)', () {
    test('calculates male bulking calories & macros accurately', () {
      final profile = useCase(
        name: 'عمرو',
        email: 'amr@nutrivision.app',
        gender: Gender.male,
        age: 23,
        heightCm: 178,
        weightKg: 75,
        targetWeightKg: 82,
        activityLevel: ActivityLevel.active,
        goal: FitnessGoal.bulking,
      );

      // BMR = 10*75 + 6.25*178 - 5*23 + 5 = 750 + 1112.5 - 115 + 5 = 1752.5 -> 1753
      expect(profile.bmr, closeTo(1753, 1));
      // TDEE = 1752.5 * 1.725 = 3023.06 -> 3023; Bulking = +400 -> 3423
      expect(profile.targetCalories, closeTo(3423, 2));
      expect(profile.targetProteinGrams, 150);
      expect(profile.targetFatsGrams, greaterThan(70));
      expect(profile.targetCarbsGrams, greaterThan(400));
    });

    test('calculates female cutting calories with safety floor >= 1200 kcal', () {
      final profile = useCase(
        name: 'سارة',
        email: 'sara@nutrivision.app',
        gender: Gender.female,
        age: 28,
        heightCm: 155,
        weightKg: 48,
        targetWeightKg: 46,
        activityLevel: ActivityLevel.sedentary,
        goal: FitnessGoal.cutting,
      );

      expect(profile.targetCalories, greaterThanOrEqualTo(1200));
      expect(profile.targetProteinGrams, closeTo(48 * 2.2, 1));
    });
  });
}
