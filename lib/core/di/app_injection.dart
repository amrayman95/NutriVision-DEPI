import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../features/ai_scanner/data/datasources/gemini_vision_remote_datasource.dart';
import '../../features/ai_scanner/di/ai_scanner_injection.dart';
import '../../features/ai_scanner/presentation/cubit/ai_scanner_cubit.dart';
import '../../features/auth_tdee/data/repositories/user_profile_repository.dart';
import '../../features/auth_tdee/presentation/cubit/auth_cubit.dart';
import '../../features/auth_tdee/presentation/cubit/tdee_calculator_cubit.dart';
import '../../features/daily_diary/data/repositories/daily_diary_repository.dart';
import '../../features/daily_diary/presentation/cubit/daily_diary_cubit.dart';
import '../../features/dashboard_analytics/presentation/cubit/analytics_cubit.dart';
import '../../features/dashboard_analytics/presentation/cubit/dashboard_cubit.dart';
import '../../features/food_database/data/datasources/egyptian_food_local_datasource.dart';
import '../../features/food_database/data/datasources/global_food_remote_datasource.dart';
import '../../features/food_database/presentation/cubit/food_search_cubit.dart';
import '../../features/smart_alternatives/data/datasources/smart_alternatives_local_datasource.dart';
import '../../features/smart_alternatives/presentation/cubit/meal_recommendation_cubit.dart';
import '../../features/smart_alternatives/presentation/cubit/smart_alternative_cubit.dart';
import '../config/app_config.dart';
import '../network/dio_client.dart';
import '../services/firebase_auth_service.dart';
import '../services/firestore_sync_service.dart';
import '../services/local_storage_service.dart';
import '../theme/theme_cubit.dart';

/// Root Dependency Injection & Cross-Module Synchronization container.
class AppProviders extends StatelessWidget {
  const AppProviders({
    super.key,
    required this.storage,
    required this.authGateway,
    required this.cloudSync,
    required this.child,
    this.geminiDataSource,
    this.globalFoodRemoteDataSource,
    this.config = const AppConfig(),
  });

  final LocalStorageService storage;
  final AuthGateway authGateway;
  final CloudSyncService cloudSync;
  final GeminiVisionRemoteDataSource? geminiDataSource;
  final GlobalFoodRemoteDataSource? globalFoodRemoteDataSource;
  final AppConfig config;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final dio = DioClient().dio;
    String? currentUid() => authGateway.currentUser?.uid;

    final profileRepo = UserProfileRepository(
      storage: storage,
      cloudSync: cloudSync,
    );
    final diaryRepo = DailyDiaryRepository(
      storage,
      cloudSync: cloudSync,
      uidProvider: currentUid,
    );
    final foodDataSource = EgyptianFoodLocalDataSource(
      storage,
      cloudSync: cloudSync,
      uidProvider: currentUid,
    );
    final smartAltDataSource = SmartAlternativesLocalDataSource(
      storage,
      cloudSync: cloudSync,
      uidProvider: currentUid,
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(storage),
        ),
        BlocProvider<AuthCubit>(
          create: (_) => AuthCubit(
            repository: profileRepo,
            authGateway: authGateway,
          )..checkSession(),
        ),
        BlocProvider<TdeeCalculatorCubit>(
          create: (_) => TdeeCalculatorCubit(repository: profileRepo),
        ),
        BlocProvider<AiScannerCubit>(
          create: (_) => AiScannerInjection.createCubit(
            config: config,
            dio: dio,
            geminiDataSource: geminiDataSource,
          ),
        ),
        BlocProvider<FoodSearchCubit>(
          create: (_) => FoodSearchCubit(
            dataSource: foodDataSource,
            remoteDataSource: globalFoodRemoteDataSource,
          ),
        ),
        BlocProvider<DailyDiaryCubit>(
          create: (_) => DailyDiaryCubit(repository: diaryRepo)..loadInitial(),
        ),
        BlocProvider<SmartAlternativeCubit>(
          create: (_) =>
              SmartAlternativeCubit(dataSource: smartAltDataSource)
                ..loadFavorites(),
        ),
        BlocProvider<MealRecommendationCubit>(
          create: (_) => MealRecommendationCubit(),
        ),
        BlocProvider<AnalyticsCubit>(
          create: (_) => AnalyticsCubit(
            storage: storage,
            cloudSync: cloudSync,
            uidProvider: currentUid,
          )..loadWeightHistory(),
        ),
        BlocProvider<DashboardCubit>(
          create: (ctx) => DashboardCubit(
            initialProfile: ctx.read<TdeeCalculatorCubit>().state.profile,
            initialLog: ctx.read<DailyDiaryCubit>().state.currentLog,
            initialStreak: ctx.read<DailyDiaryCubit>().state.streakDays,
          ),
        ),
      ],
      child: _CrossModuleSyncListener(child: child),
    );
  }
}

class _CrossModuleSyncListener extends StatelessWidget {
  const _CrossModuleSyncListener({required this.child});

  final Widget child;

  void _syncModules(BuildContext context) {
    final profile = context.read<TdeeCalculatorCubit>().state.profile;
    final diaryState = context.read<DailyDiaryCubit>().state;
    final todayKey = DailyDiaryRepository.formatDateKey(DateTime.now());
    final todayLog = diaryState.allLogs[todayKey] ?? diaryState.currentLog;

    context.read<DashboardCubit>().sync(
          profile: profile,
          todayLog: todayLog,
          streakDays: diaryState.streakDays,
        );

    context.read<AnalyticsCubit>().updateFromLogs(diaryState.allLogs);

    context.read<MealRecommendationCubit>().recalculate(
          remainingCalories: profile.targetCalories - todayLog.totalCalories,
          remainingProteinGrams:
              profile.targetProteinGrams - todayLog.totalProteinGrams,
        );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<AuthCubit, AuthState>(
          listener: (ctx, state) {
            if (state is AuthAuthenticated) {
              ctx.read<TdeeCalculatorCubit>().loadFromProfile(state.profile);
              ctx.read<DailyDiaryCubit>().loadInitial();
              ctx.read<SmartAlternativeCubit>().loadFavorites();
              ctx.read<AnalyticsCubit>().loadWeightHistory();
              _syncModules(ctx);
            }
          },
        ),
        BlocListener<TdeeCalculatorCubit, TdeeCalculatorState>(
          listener: (ctx, _) => _syncModules(ctx),
        ),
        BlocListener<DailyDiaryCubit, DailyDiaryState>(
          listener: (ctx, _) => _syncModules(ctx),
        ),
      ],
      child: child,
    );
  }
}
