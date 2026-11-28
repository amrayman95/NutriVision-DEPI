import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../auth_tdee/domain/entities/user_profile_entity.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';

class DashboardState extends Equatable {
  const DashboardState({
    required this.profile,
    required this.todayLog,
    required this.streakDays,
  });

  final UserProfileEntity profile;
  final DailyLogEntity todayLog;
  final int streakDays;

  double get consumedCalories => todayLog.totalCalories;
  double get remainingCalories =>
      (profile.targetCalories - consumedCalories).clamp(-5000.0, 10000.0);
  double get calorieProgress =>
      profile.targetCalories <= 0
          ? 0.0
          : (consumedCalories / profile.targetCalories).clamp(0.0, 1.0);

  @override
  List<Object?> get props => [profile, todayLog, streakDays];
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit({
    required UserProfileEntity initialProfile,
    required DailyLogEntity initialLog,
    required int initialStreak,
  }) : super(
          DashboardState(
            profile: initialProfile,
            todayLog: initialLog,
            streakDays: initialStreak,
          ),
        );

  void sync({
    required UserProfileEntity profile,
    required DailyLogEntity todayLog,
    required int streakDays,
  }) {
    emit(
      DashboardState(
        profile: profile,
        todayLog: todayLog,
        streakDays: streakDays,
      ),
    );
  }
}
