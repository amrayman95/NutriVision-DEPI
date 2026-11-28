import 'dart:convert';

import '../../../../core/services/local_storage_service.dart';
import '../../domain/entities/user_profile_entity.dart';
import '../../domain/usecases/calculate_tdee_usecase.dart';

class UserProfileRepository {
  const UserProfileRepository({
    required LocalStorageService storage,
    CalculateTdeeUseCase calculateTdeeUseCase = const CalculateTdeeUseCase(),
  }) : this._(
          storage: storage,
          calculateTdeeUseCase: calculateTdeeUseCase,
        );

  const UserProfileRepository._({
    required this._storage,
    required this._calculateTdeeUseCase,
  });

  final LocalStorageService _storage;
  final CalculateTdeeUseCase _calculateTdeeUseCase;

  static const String _profileKey = 'user_profile_v1';
  static const String _loggedInKey = 'user_logged_in_v1';

  bool isLoggedIn() => _storage.getString(_loggedInKey) == 'true';

  Future<void> setLoggedIn(bool value) async {
    await _storage.setString(_loggedInKey, value.toString());
  }

  UserProfileEntity? getSavedProfile() {
    final raw = _storage.getString(_profileKey);
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      return UserProfileEntity.fromJson(map);
    } catch (_) {
      return null;
    }
  }

  UserProfileEntity createDefaultProfile({
    String name = 'عمرو أيمن',
    String email = 'amr@nutrivision.app',
  }) {
    return _calculateTdeeUseCase(
      name: name,
      email: email,
      gender: Gender.male,
      age: 23,
      heightCm: 178,
      weightKg: 75,
      targetWeightKg: 82,
      activityLevel: ActivityLevel.active,
      goal: FitnessGoal.bulking,
      onboardingCompleted: false,
    );
  }

  Future<void> saveProfile(UserProfileEntity profile) async {
    await _storage.setString(_profileKey, jsonEncode(profile.toJson()));
  }

  Future<void> logout() async {
    await setLoggedIn(false);
  }
}
