import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/di/app_injection.dart';
import 'package:nutrivision/core/services/firebase_auth_service.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/auth_tdee/domain/usecases/calculate_tdee_usecase.dart';
import 'package:nutrivision/features/auth_tdee/presentation/cubit/auth_cubit.dart';
import 'package:nutrivision/features/auth_tdee/presentation/cubit/tdee_calculator_cubit.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/cubit/daily_diary_cubit.dart';
import 'package:nutrivision/features/dashboard_analytics/domain/entities/weight_entry_entity.dart';
import 'package:nutrivision/features/dashboard_analytics/presentation/cubit/analytics_cubit.dart';
import 'package:nutrivision/features/food_database/data/datasources/egyptian_food_local_datasource.dart';
import 'package:nutrivision/features/food_database/domain/entities/food_item_entity.dart';
import 'package:nutrivision/features/food_database/presentation/cubit/food_search_cubit.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';

class _InMemoryCloudStore implements CloudSyncService {
  final Map<String, UserProfileEntity> profiles = {};
  final Map<String, Map<String, DailyLogEntity>> dailyLogs = {};
  final Map<String, List<FoodItemEntity>> customMeals = {};
  final Map<String, List<FoodItemEntity>> favorites = {};
  final Map<String, List<WeightEntryEntity>> weights = {};

  @override
  Future<UserProfileEntity?> fetchUserProfile(String uid) async => profiles[uid];

  @override
  Future<void> saveUserProfile(String uid, UserProfileEntity profile) async {
    profiles[uid] = profile;
  }

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) async =>
      Map<String, DailyLogEntity>.from(dailyLogs[uid] ?? const {});

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) async {
    dailyLogs.putIfAbsent(uid, () => {})[log.dateKey] = log;
  }

  @override
  Future<List<FoodItemEntity>> fetchCustomMeals(String uid) async =>
      List<FoodItemEntity>.from(customMeals[uid] ?? const []);

  @override
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal) async {
    customMeals.putIfAbsent(uid, () => []).add(meal);
  }

  @override
  Future<List<FoodItemEntity>> fetchFavorites(String uid) async =>
      List<FoodItemEntity>.from(favorites[uid] ?? const []);

  @override
  Future<void> saveFavorite(String uid, FoodItemEntity food) async {
    favorites.putIfAbsent(uid, () => []).add(food);
  }

  @override
  Future<void> deleteFavorite(String uid, String foodId) async {
    favorites[uid]?.removeWhere((f) => f.id == foodId);
  }

  @override
  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid) async =>
      List<WeightEntryEntity>.from(weights[uid] ?? const []);

  @override
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry) async {
    weights.putIfAbsent(uid, () => []).add(entry);
  }

  @override
  Future<void> deleteAllUserData(String uid) async {
    profiles.remove(uid);
    dailyLogs.remove(uid);
    customMeals.remove(uid);
    favorites.remove(uid);
    weights.remove(uid);
  }
}

class _SwitchableAuthGateway implements AuthGateway {
  AuthSessionUser? _user;

  @override
  AuthSessionUser? get currentUser => _user;

  @override
  Future<AuthSessionUser?> waitForCurrentUser() async => _user;

  @override
  Future<AuthSessionUser> signInWithEmail(String email, String password) async {
    final trimmed = email.trim();
    return _user = AuthSessionUser(
      uid: 'uid_$trimmed',
      email: trimmed,
      displayName: trimmed.split('@').first,
    );
  }

  @override
  Future<AuthSessionUser> registerWithEmail(
    String name,
    String email,
    String password,
  ) async {
    final trimmed = email.trim();
    return _user = AuthSessionUser(
      uid: 'uid_$trimmed',
      email: trimmed,
      displayName: name.trim(),
    );
  }

  @override
  Future<AuthSessionUser> signInWithGoogle() async {
    return _user = const AuthSessionUser(
      uid: 'uid_google_user_b',
      email: 'userb@gmail.com',
      displayName: 'User B',
    );
  }

  @override
  Future<void> signOut() async {
    _user = null;
  }

  @override
  Future<void> deleteAccount() async {
    _user = null;
  }
}

void main() {
  testWidgets(
      'Switching accounts on same device completely isolates Hive & Cubit state and restores each user cloud data',
      (tester) async {
    final storage = InMemoryLocalStorageService();
    final cloud = _InMemoryCloudStore();
    final auth = _SwitchableAuthGateway();

    const tdee = CalculateTdeeUseCase();
    final profileB = tdee(
      name: 'User B',
      email: 'userb@gmail.com',
      gender: Gender.female,
      age: 26,
      heightCm: 165,
      weightKg: 60,
      targetWeightKg: 58,
      activityLevel: ActivityLevel.moderate,
      goal: FitnessGoal.cutting,
      onboardingCompleted: true,
    );
    cloud.profiles['uid_google_user_b'] = profileB;
    cloud.weights['uid_google_user_b'] = [
      WeightEntryEntity(
        id: 'wb_1',
        date: DateTime(2026, 11, 28),
        weightKg: 60.0,
      ),
    ];

    late BuildContext rootCtx;
    await tester.pumpWidget(
      AppProviders(
        storage: storage,
        authGateway: auth,
        cloudSync: cloud,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) {
              rootCtx = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Preserve device-level preference across account switches
    await storage.setString('theme_mode_v1', 'dark');
    await storage.setString(
      'ai_daily_usage_v1',
      '{"date":"2026-11-29","count":3}',
    );

    // 1. User A signs in and records meal, weight, favorite, and custom meal
    await rootCtx
        .read<AuthCubit>()
        .loginWithEmail(email: 'usera@test.com', password: 'password123');
    await tester.pumpAndSettle();

    final chicken = EgyptianFoodLocalDataSource.builtInFoods
        .firstWhere((f) => f.id == 'prot_chicken_breast');
    final banana = EgyptianFoodLocalDataSource.builtInFoods
        .firstWhere((f) => f.id == 'fruit_banana');

    await rootCtx
        .read<DailyDiaryCubit>()
        .addFoodItem(food: chicken, grams: 200, slot: MealSlot.lunch);
    await rootCtx.read<AnalyticsCubit>().logWeight(88.5);
    await rootCtx.read<SmartAlternativeCubit>().toggleFavorite(banana);
    await rootCtx.read<FoodSearchCubit>().saveCustomMeal(
          nameAr: 'وجبة المستخدم الأول الخاصة',
          components: [(food: chicken, grams: 150)],
        );
    await tester.pumpAndSettle();

    expect(rootCtx.read<DailyDiaryCubit>().state.currentLog.items, hasLength(1));
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory.single.weightKg, 88.5);
    expect(rootCtx.read<SmartAlternativeCubit>().state.favorites, hasLength(1));
    expect(
      rootCtx
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وجبة المستخدم الأول الخاصة'),
      isTrue,
    );

    // 2. User A logs out -> all user Hive keys & Cubits must be wiped, device prefs kept
    await rootCtx.read<AuthCubit>().logout();
    await tester.pumpAndSettle();

    expect(storage.getString('user_profile_v1'), isNull);
    expect(storage.getString('daily_logs_v1'), isNull);
    expect(storage.getString('custom_meals_v1'), isNull);
    expect(storage.getString('favorite_foods_v2'), isNull);
    expect(storage.getString('weight_history_v1'), isNull);
    expect(storage.getString('theme_mode_v1'), 'dark');
    expect(storage.getString('ai_daily_usage_v1'), isNotNull);

    expect(rootCtx.read<DailyDiaryCubit>().state.allLogs, isEmpty);
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory, isEmpty);
    expect(rootCtx.read<SmartAlternativeCubit>().state.favorites, isEmpty);
    expect(
      rootCtx
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وجبة المستخدم الأول الخاصة'),
      isFalse,
    );

    // 3. User B logs in via Gmail on same device -> sees ZERO of User A's data
    await rootCtx.read<AuthCubit>().signInWithGoogle();
    await tester.pumpAndSettle();

    expect(rootCtx.read<TdeeCalculatorCubit>().state.profile.email, 'userb@gmail.com');
    expect(rootCtx.read<DailyDiaryCubit>().state.currentLog.items, isEmpty);
    expect(rootCtx.read<SmartAlternativeCubit>().state.favorites, isEmpty);
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory, hasLength(1));
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory.single.weightKg, 60.0);
    expect(
      rootCtx
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وجبة المستخدم الأول الخاصة'),
      isFalse,
    );

    // 4. Direct account switch User B -> User A WITHOUT logout still isolates User A & restores User A cloud data
    await rootCtx
        .read<AuthCubit>()
        .loginWithEmail(email: 'usera@test.com', password: 'password123');
    await tester.pumpAndSettle();

    expect(rootCtx.read<TdeeCalculatorCubit>().state.profile.email, 'usera@test.com');
    expect(rootCtx.read<DailyDiaryCubit>().state.currentLog.items, hasLength(1));
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory, hasLength(1));
    expect(rootCtx.read<AnalyticsCubit>().state.weightHistory.single.weightKg, 88.5);
    expect(rootCtx.read<SmartAlternativeCubit>().state.favorites, hasLength(1));
    expect(
      rootCtx
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وجبة المستخدم الأول الخاصة'),
      isTrue,
    );
  });

  testWidgets(
      'Second device with completely empty Hive restores full user profile, diary meals, weights, favorites, and custom meals from Cloud Firestore',
      (tester) async {
    final phone1Storage = InMemoryLocalStorageService();
    final phone2Storage = InMemoryLocalStorageService();
    final sharedCloud = _InMemoryCloudStore();

    // Phone 1 registers, completes onboarding, and logs data
    final auth1 = _SwitchableAuthGateway();
    late BuildContext phone1Ctx;
    await tester.pumpWidget(
      AppProviders(
        storage: phone1Storage,
        authGateway: auth1,
        cloudSync: sharedCloud,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) {
              phone1Ctx = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await phone1Ctx.read<AuthCubit>().register(
          name: 'مستخدم هاتف 1',
          email: 'sync@test.com',
          password: 'password123',
        );
    await tester.pumpAndSettle();

    const tdee = CalculateTdeeUseCase();
    final completedProfile = tdee(
      name: 'مستخدم هاتف 1',
      email: 'sync@test.com',
      gender: Gender.male,
      age: 28,
      heightCm: 180,
      weightKg: 82,
      targetWeightKg: 76,
      activityLevel: ActivityLevel.active,
      goal: FitnessGoal.cutting,
      onboardingCompleted: true,
    );
    await phone1Ctx.read<AuthCubit>().updateSessionProfile(completedProfile);

    final salmon = EgyptianFoodLocalDataSource.builtInFoods
        .firstWhere((f) => f.id == 'prot_chicken_breast');
    await phone1Ctx
        .read<DailyDiaryCubit>()
        .addFoodItem(food: salmon, grams: 250, slot: MealSlot.lunch);
    await phone1Ctx.read<DailyDiaryCubit>().addWater(750);
    await phone1Ctx.read<AnalyticsCubit>().logWeight(82.0);
    await phone1Ctx.read<SmartAlternativeCubit>().toggleFavorite(salmon);
    await phone1Ctx.read<FoodSearchCubit>().saveCustomMeal(
          nameAr: 'وصفة هاتف 1',
          components: [(food: salmon, grams: 200)],
        );
    await tester.pumpAndSettle();
    expect(
      phone1Ctx.read<DailyDiaryCubit>().state.currentLog.isPendingSync,
      isFalse,
    );

    // Phone 2 starts fresh with an empty Hive and signs in to the same account
    final auth2 = _SwitchableAuthGateway();
    late BuildContext phone2Ctx;
    await tester.pumpWidget(
      AppProviders(
        storage: phone2Storage,
        authGateway: auth2,
        cloudSync: sharedCloud,
        child: MaterialApp(
          home: Builder(
            builder: (ctx) {
              phone2Ctx = ctx;
              return const SizedBox.shrink();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await phone2Ctx
        .read<AuthCubit>()
        .loginWithEmail(email: 'sync@test.com', password: 'password123');
    await tester.pumpAndSettle();

    final phone2Profile = phone2Ctx.read<TdeeCalculatorCubit>().state.profile;
    expect(phone2Profile.onboardingCompleted, isTrue);
    expect(phone2Profile.targetCalories, completedProfile.targetCalories);
    expect(phone2Ctx.read<DailyDiaryCubit>().state.currentLog.items, hasLength(1));
    expect(phone2Ctx.read<DailyDiaryCubit>().state.currentLog.waterMl, 750);
    expect(phone2Ctx.read<AnalyticsCubit>().state.weightHistory.single.weightKg, 82.0);
    expect(phone2Ctx.read<SmartAlternativeCubit>().state.favorites, hasLength(1));
    expect(
      phone2Ctx
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وصفة هاتف 1'),
      isTrue,
    );
  });
}
