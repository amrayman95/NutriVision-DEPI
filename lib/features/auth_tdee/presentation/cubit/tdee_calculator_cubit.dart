import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/user_profile_repository.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/usecases/calculate_tdee_usecase.dart';

class TdeeCalculatorState extends Equatable {
  const TdeeCalculatorState({
    required this.profile,
    this.isSaving = false,
  });

  final UserProfileEntity profile;
  final bool isSaving;

  TdeeCalculatorState copyWith({
    UserProfileEntity? profile,
    bool? isSaving,
  }) {
    return TdeeCalculatorState(
      profile: profile ?? this.profile,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  @override
  List<Object?> get props => [profile, isSaving];
}

class TdeeCalculatorCubit extends Cubit<TdeeCalculatorState> {
  TdeeCalculatorCubit({
    required UserProfileRepository repository,
    CalculateTdeeUseCase calculateTdeeUseCase = const CalculateTdeeUseCase(),
  }) : this._(
          repository: repository,
          calculateTdeeUseCase: calculateTdeeUseCase,
        );

  TdeeCalculatorCubit._({
    required this._repository,
    required this._calculateTdeeUseCase,
  }) : super(
          TdeeCalculatorState(
            profile: _repository.getSavedProfile() ??
                _repository.createDefaultProfile(),
          ),
        );

  final UserProfileRepository _repository;
  final CalculateTdeeUseCase _calculateTdeeUseCase;

  void loadFromProfile(UserProfileEntity profile) {
    emit(TdeeCalculatorState(profile: profile));
  }

  void updateInputs({
    String? name,
    String? email,
    Gender? gender,
    int? age,
    double? heightCm,
    double? weightKg,
    double? targetWeightKg,
    ActivityLevel? activityLevel,
    FitnessGoal? goal,
    bool? onboardingCompleted,
  }) {
    final current = state.profile;
    final recalculated = _calculateTdeeUseCase(
      name: name ?? current.name,
      email: email ?? current.email,
      gender: gender ?? current.gender,
      age: age ?? current.age,
      heightCm: heightCm ?? current.heightCm,
      weightKg: weightKg ?? current.weightKg,
      targetWeightKg: targetWeightKg ?? current.targetWeightKg,
      activityLevel: activityLevel ?? current.activityLevel,
      goal: goal ?? current.goal,
      onboardingCompleted: onboardingCompleted ?? current.onboardingCompleted,
    );
    emit(state.copyWith(profile: recalculated));
  }

  Future<UserProfileEntity> saveAndCompleteOnboarding() async {
    emit(state.copyWith(isSaving: true));
    final completed = state.profile.copyWith(onboardingCompleted: true);
    await _repository.saveProfile(completed);
    emit(TdeeCalculatorState(profile: completed, isSaving: false));
    return completed;
  }

  Future<UserProfileEntity> saveGoalSettings() async {
    emit(state.copyWith(isSaving: true));
    await _repository.saveProfile(state.profile);
    emit(state.copyWith(isSaving: false));
    return state.profile;
  }
}
