import 'dart:async';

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
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/cubit/daily_diary_cubit.dart';
import 'package:nutrivision/features/dashboard_analytics/domain/entities/weight_entry_entity.dart';
import 'package:nutrivision/features/dashboard_analytics/presentation/cubit/analytics_cubit.dart';
import 'package:nutrivision/features/dashboard_analytics/presentation/cubit/dashboard_cubit.dart';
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

  final _profileControllers =
      <String, StreamController<UserProfileEntity?>>{};
  final _logsControllers =
      <String, StreamController<Map<String, DailyLogEntity>>>{};
  final _customMealsControllers =
      <String, StreamController<List<FoodItemEntity>>>{};
  final _favoritesControllers =
      <String, StreamController<List<FoodItemEntity>>>{};
  final _weightsControllers =
      <String, StreamController<List<WeightEntryEntity>>>{};

  void dispose() {
    for (final c in _profileControllers.values) {
      c.close();
    }
    for (final c in _logsControllers.values) {
      c.close();
    }
    for (final c in _customMealsControllers.values) {
      c.close();
    }
    for (final c in _favoritesControllers.values) {
      c.close();
    }
    for (final c in _weightsControllers.values) {
      c.close();
    }
  }

  @override
  Future<UserProfileEntity?> fetchUserProfile(String uid) async => profiles[uid];

  @override
  Stream<UserProfileEntity?> watchUserProfile(String uid) =>
      _profileControllers
          .putIfAbsent(uid, StreamController<UserProfileEntity?>.broadcast)
          .stream;

  @override
  Future<void> saveUserProfile(String uid, UserProfileEntity profile) async {
    profiles[uid] = profile;
    _profileControllers[uid]?.add(profile);
  }

  @override
  Future<Map<String, DailyLogEntity>> fetchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) async =>
      Map<String, DailyLogEntity>.from(dailyLogs[uid] ?? const {});

  @override
  Stream<Map<String, DailyLogEntity>> watchDailyLogs(
    String uid, {
    int recentDaysLimit = 30,
  }) =>
      _logsControllers
          .putIfAbsent(
            uid,
            StreamController<Map<String, DailyLogEntity>>.broadcast,
          )
          .stream;

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) async {
    final syncedLog = log.copyWith(isPendingSync: false);
    final map = dailyLogs.putIfAbsent(uid, () => {});
    map[log.dateKey] = syncedLog;
    _logsControllers[uid]?.add(Map<String, DailyLogEntity>.from(map));
  }

  @override
  Future<List<FoodItemEntity>> fetchCustomMeals(String uid) async =>
      List<FoodItemEntity>.from(customMeals[uid] ?? const []);

  @override
  Stream<List<FoodItemEntity>> watchCustomMeals(String uid) =>
      _customMealsControllers
          .putIfAbsent(uid, StreamController<List<FoodItemEntity>>.broadcast)
          .stream;

  @override
  Future<void> saveCustomMeal(String uid, FoodItemEntity meal) async {
    final list = customMeals.putIfAbsent(uid, () => []);
    list.insert(0, meal);
    _customMealsControllers[uid]?.add(List<FoodItemEntity>.from(list));
  }

  @override
  Future<List<FoodItemEntity>> fetchFavorites(String uid) async =>
      List<FoodItemEntity>.from(favorites[uid] ?? const []);

  @override
  Stream<List<FoodItemEntity>> watchFavorites(String uid) =>
      _favoritesControllers
          .putIfAbsent(uid, StreamController<List<FoodItemEntity>>.broadcast)
          .stream;

  @override
  Future<void> saveFavorite(String uid, FoodItemEntity food) async {
    final list = favorites.putIfAbsent(uid, () => []);
    list.removeWhere((f) => f.id == food.id);
    list.insert(0, food);
    _favoritesControllers[uid]?.add(List<FoodItemEntity>.from(list));
  }

  @override
  Future<void> deleteFavorite(String uid, String foodId) async {
    final list = favorites.putIfAbsent(uid, () => []);
    list.removeWhere((f) => f.id == foodId);
    _favoritesControllers[uid]?.add(List<FoodItemEntity>.from(list));
  }

  @override
  Future<List<WeightEntryEntity>> fetchWeightEntries(String uid) async =>
      List<WeightEntryEntity>.from(weights[uid] ?? const []);

  @override
  Stream<List<WeightEntryEntity>> watchWeightEntries(String uid) =>
      _weightsControllers
          .putIfAbsent(uid, StreamController<List<WeightEntryEntity>>.broadcast)
          .stream;

  @override
  Future<void> saveWeightEntry(String uid, WeightEntryEntity entry) async {
    final list = weights.putIfAbsent(uid, () => []);
    list.add(entry);
    _weightsControllers[uid]?.add(List<WeightEntryEntity>.from(list));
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

  testWidgets(
      'Simultaneous two-device live sync pushes Phone 1 edits & deletions to Phone 2 instantaneously without refresh',
      (tester) async {
    final phone1Storage = InMemoryLocalStorageService();
    final phone2Storage = InMemoryLocalStorageService();
    final liveCloud = _InMemoryCloudStore();
    addTearDown(liveCloud.dispose);

    const tdee = CalculateTdeeUseCase();
    final initialProfile = tdee(
      name: 'عمرو لايف',
      email: 'live@test.com',
      gender: Gender.male,
      age: 24,
      heightCm: 178,
      weightKg: 75,
      targetWeightKg: 80,
      activityLevel: ActivityLevel.active,
      goal: FitnessGoal.bulking,
      onboardingCompleted: true,
    );
    liveCloud.profiles['uid_live@test.com'] = initialProfile;

    final auth1 = _SwitchableAuthGateway();
    final auth2 = _SwitchableAuthGateway();
    late BuildContext p1;
    late BuildContext p2;

    await tester.pumpWidget(
      Row(
        textDirection: TextDirection.ltr,
        children: [
          Expanded(
            child: AppProviders(
              storage: phone1Storage,
              authGateway: auth1,
              cloudSync: liveCloud,
              child: MaterialApp(
                home: Builder(
                  builder: (ctx) {
                    p1 = ctx;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: AppProviders(
              storage: phone2Storage,
              authGateway: auth2,
              cloudSync: liveCloud,
              child: MaterialApp(
                home: Builder(
                  builder: (ctx) {
                    p2 = ctx;
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    // Both devices open the same account simultaneously
    await p1
        .read<AuthCubit>()
        .loginWithEmail(email: 'live@test.com', password: 'password123');
    await p2
        .read<AuthCubit>()
        .loginWithEmail(email: 'live@test.com', password: 'password123');
    await tester.pumpAndSettle();

    expect(p2.read<DailyDiaryCubit>().state.currentLog.items, isEmpty);

    // Phone 1 adds a meal, water, weight, favorite, custom meal, and updates target profile
    final chicken = EgyptianFoodLocalDataSource.builtInFoods
        .firstWhere((f) => f.id == 'prot_chicken_breast');
    await p1
        .read<DailyDiaryCubit>()
        .addFoodItem(food: chicken, grams: 200, slot: MealSlot.lunch);
    await p1.read<DailyDiaryCubit>().addWater(500);
    await p1.read<AnalyticsCubit>().logWeight(76.2);
    await p1.read<SmartAlternativeCubit>().toggleFavorite(chicken);
    await p1.read<FoodSearchCubit>().saveCustomMeal(
          nameAr: 'وجبة لايف فورية',
          components: [(food: chicken, grams: 150)],
        );
    final updatedProfile = initialProfile.copyWith(targetCalories: 2650);
    await p1.read<AuthCubit>().updateSessionProfile(updatedProfile);
    await tester.pumpAndSettle();

    // Phone 2 updates instantaneously WITHOUT calling refresh or restarting!
    expect(p2.read<DailyDiaryCubit>().state.currentLog.items, hasLength(1));
    expect(p2.read<DailyDiaryCubit>().state.currentLog.waterMl, 500);
    expect(p2.read<DashboardCubit>().state.consumedCalories, greaterThan(0));
    expect(p2.read<AnalyticsCubit>().state.weightHistory.single.weightKg, 76.2);
    expect(p2.read<SmartAlternativeCubit>().state.favorites, hasLength(1));
    expect(
      p2
          .read<FoodSearchCubit>()
          .state
          .results
          .any((f) => f.nameAr == 'وجبة لايف فورية'),
      isTrue,
    );
    expect(p2.read<TdeeCalculatorCubit>().state.profile.targetCalories, 2650);

    // Deleting meal & removing favorite on Phone 1 also removes them live on Phone 2
    final itemId = p1.read<DailyDiaryCubit>().state.currentLog.items.single.id;
    await p1.read<DailyDiaryCubit>().removeItem(itemId);
    await p1.read<SmartAlternativeCubit>().toggleFavorite(chicken);
    await tester.pumpAndSettle();

    expect(p2.read<DailyDiaryCubit>().state.currentLog.items, isEmpty);
    expect(p2.read<SmartAlternativeCubit>().state.favorites, isEmpty);
  });

  test(
      'All 3,500+ built-in catalog foods satisfy Firestore security rules bounds for logging and favorites',
      () {
    final foods = EgyptianFoodLocalDataSource.builtInFoods;
    expect(foods.length, greaterThanOrEqualTo(3000));

    for (final food in foods) {
      expect(food.id.length, inInclusiveRange(1, 128), reason: food.id);
      expect(food.nameAr.length, inInclusiveRange(1, 150), reason: food.id);
      if (food.nameEn != null) {
        expect(food.nameEn!.length, lessThanOrEqualTo(150), reason: food.id);
      }
      expect(
        food.caloriesPer100g,
        inInclusiveRange(0.0, 2000.0),
        reason: food.id,
      );
      expect(
        food.proteinPer100g,
        inInclusiveRange(0.0, 105.0),
        reason: food.id,
      );
      expect(
        food.carbsPer100g,
        inInclusiveRange(0.0, 105.0),
        reason: food.id,
      );
      expect(
        food.fatsPer100g,
        inInclusiveRange(0.0, 105.0),
        reason: food.id,
      );
      expect(
        food.fiberPer100g,
        inInclusiveRange(0.0, 105.0),
        reason: food.id,
      );
      expect(
        food.availableUnits.length,
        lessThanOrEqualTo(20),
        reason: food.id,
      );
      for (final unit in food.availableUnits) {
        expect(unit.labelAr.length, inInclusiveRange(1, 60), reason: food.id);
        expect(
          unit.gramsPerUnit,
          inInclusiveRange(0.01, 5000.0),
          reason: food.id,
        );
      }
      if (food.ingredientsSummary != null) {
        expect(
          food.ingredientsSummary!.length,
          lessThanOrEqualTo(500),
          reason: food.id,
        );
      }
    }
  });

  test(
      'Rapid consecutive diary edits do not revert to stale state when an earlier cloud ACK completes late',
      () async {
    final storage = InMemoryLocalStorageService();
    final firstWriteCompleter = Completer<void>();
    var writeCount = 0;

    final delayedCloud = _DelayedFirstSaveCloud(
      onSave: (log) async {
        writeCount++;
        if (writeCount == 1) {
          await firstWriteCompleter.future;
        }
      },
    );

    final repo = DailyDiaryRepository(
      storage,
      cloudSync: delayedCloud,
      uidProvider: () => 'uid_fast_tap',
    );
    final cubit = DailyDiaryCubit(repository: repo);
    addTearDown(cubit.close);
    await cubit.loadInitial();

    // Tap 1 (+250 ml) starts uploading; Tap 2 (+250 ml) fires before Tap 1 completes
    final firstTap = cubit.addWater(250);
    await Future<void>.delayed(Duration.zero);
    final secondTap = cubit.addWater(250);
    await secondTap;

    expect(cubit.state.currentLog.waterMl, 500);
    expect(cubit.state.currentLog.isPendingSync, isFalse);

    // Late ACK from Tap 1 must NOT overwrite waterMl back to 250!
    firstWriteCompleter.complete();
    await firstTap;

    expect(cubit.state.currentLog.waterMl, 500);
    expect(cubit.state.currentLog.isPendingSync, isFalse);
  });
}

class _DelayedFirstSaveCloud extends NoOpCloudSyncService {
  const _DelayedFirstSaveCloud({required this.onSave});

  final Future<void> Function(DailyLogEntity log) onSave;

  @override
  Future<void> saveDailyLog(String uid, DailyLogEntity log) => onSave(log);
}
