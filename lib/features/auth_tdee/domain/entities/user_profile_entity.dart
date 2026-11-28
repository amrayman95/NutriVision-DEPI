import 'package:equatable/equatable.dart';

enum Gender { male, female }

enum ActivityLevel {
  sedentary(1.2, 'خامل (بدون تمرين)'),
  light(1.375, 'نشاط خفيف (1-3 أيام)'),
  moderate(1.55, 'نشاط متوسط (3-5 أيام)'),
  active(1.725, 'نشيط جداً (6-7 أيام)'),
  veryActive(1.9, 'رياضي محترف (تمرينين يومياً)');

  const ActivityLevel(this.multiplier, this.labelAr);
  final double multiplier;
  final String labelAr;
}

enum FitnessGoal {
  cutting('تنشيف وخسارة دهون', -500),
  maintenance('ثبات والحفاظ على الوزن', 0),
  bulking('تضخيم وبناء عضلات', 400);

  const FitnessGoal(this.labelAr, this.calorieDelta);
  final String labelAr;
  final int calorieDelta;
}

class UserProfileEntity extends Equatable {
  const UserProfileEntity({
    required this.name,
    required this.email,
    required this.gender,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    required this.targetWeightKg,
    required this.activityLevel,
    required this.goal,
    required this.bmr,
    required this.tdee,
    required this.targetCalories,
    required this.targetProteinGrams,
    required this.targetCarbsGrams,
    required this.targetFatsGrams,
    this.dailyWaterGoalMl = 3000,
    this.onboardingCompleted = false,
  });

  factory UserProfileEntity.fromJson(Map<String, dynamic> json) {
    return UserProfileEntity(
      name: json['name'] as String? ?? 'بطل NutriVision',
      email: json['email'] as String? ?? 'user@nutrivision.app',
      gender: Gender.values.byName(json['gender'] as String? ?? 'male'),
      age: (json['age'] as num?)?.toInt() ?? 24,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 178,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 75,
      targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 82,
      activityLevel: ActivityLevel.values
          .byName(json['activityLevel'] as String? ?? 'moderate'),
      goal: FitnessGoal.values.byName(json['goal'] as String? ?? 'bulking'),
      bmr: (json['bmr'] as num?)?.toDouble() ?? 1750,
      tdee: (json['tdee'] as num?)?.toDouble() ?? 2712,
      targetCalories: (json['targetCalories'] as num?)?.toDouble() ?? 3112,
      targetProteinGrams:
          (json['targetProteinGrams'] as num?)?.toDouble() ?? 150,
      targetCarbsGrams: (json['targetCarbsGrams'] as num?)?.toDouble() ?? 433,
      targetFatsGrams: (json['targetFatsGrams'] as num?)?.toDouble() ?? 86,
      dailyWaterGoalMl: (json['dailyWaterGoalMl'] as num?)?.toInt() ?? 3000,
      onboardingCompleted: json['onboardingCompleted'] as bool? ?? false,
    );
  }

  final String name;
  final String email;
  final Gender gender;
  final int age;
  final double heightCm;
  final double weightKg;
  final double targetWeightKg;
  final ActivityLevel activityLevel;
  final FitnessGoal goal;
  final double bmr;
  final double tdee;
  final double targetCalories;
  final double targetProteinGrams;
  final double targetCarbsGrams;
  final double targetFatsGrams;
  final int dailyWaterGoalMl;
  final bool onboardingCompleted;

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'gender': gender.name,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'targetWeightKg': targetWeightKg,
      'activityLevel': activityLevel.name,
      'goal': goal.name,
      'bmr': bmr,
      'tdee': tdee,
      'targetCalories': targetCalories,
      'targetProteinGrams': targetProteinGrams,
      'targetCarbsGrams': targetCarbsGrams,
      'targetFatsGrams': targetFatsGrams,
      'dailyWaterGoalMl': dailyWaterGoalMl,
      'onboardingCompleted': onboardingCompleted,
    };
  }

  UserProfileEntity copyWith({
    String? name,
    String? email,
    Gender? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    FitnessGoal? goal,
    double? bmr,
    double? tdee,
    double? targetCalories,
    double? targetProteinGrams,
    double? targetCarbsGrams,
    double? targetFatsGrams,
    int? dailyWaterGoalMl,
    bool? onboardingCompleted,
  }) {
    return UserProfileEntity(
      name: name ?? this.name,
      email: email ?? this.email,
      gender: gender ?? this.gender,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      activityLevel: activityLevel ?? this.activityLevel,
      goal: goal ?? this.goal,
      bmr: bmr ?? this.bmr,
      tdee: tdee ?? this.tdee,
      targetCalories: targetCalories ?? this.targetCalories,
      targetProteinGrams: targetProteinGrams ?? this.targetProteinGrams,
      targetCarbsGrams: targetCarbsGrams ?? this.targetCarbsGrams,
      targetFatsGrams: targetFatsGrams ?? this.targetFatsGrams,
      dailyWaterGoalMl: dailyWaterGoalMl ?? this.dailyWaterGoalMl,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
    );
  }

  @override
  List<Object?> get props => [
        name,
        email,
        gender,
        age,
        heightCm,
        weightKg,
        targetWeightKg,
        activityLevel,
        goal,
        bmr,
        tdee,
        targetCalories,
        targetProteinGrams,
        targetCarbsGrams,
        targetFatsGrams,
        dailyWaterGoalMl,
        onboardingCompleted,
      ];
}
