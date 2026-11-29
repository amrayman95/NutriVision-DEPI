import 'package:dio/dio.dart';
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
class AppProviders extends StatefulWidget {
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
  State<AppProviders> createState() => _AppProvidersState();
}

class _AppProvidersState extends State<AppProviders> {
  late final Dio _dio;
  late final UserProfileRepository _profileRepo;
  late final DailyDiaryRepository _diaryRepo;
  late final EgyptianFoodLocalDataSource _foodDataSource;
  late final SmartAlternativesLocalDataSource _smartAltDataSource;

  String? _currentUid() => widget.authGateway.currentUser?.uid;

  @override
  void initState() {
    super.initState();
    _dio = DioClient().dio;
    _profileRepo = UserProfileRepository(
      storage: widget.storage,
      cloudSync: widget.cloudSync,
    );
    _diaryRepo = DailyDiaryRepository(
      widget.storage,
      cloudSync: widget.cloudSync,
      uidProvider: _currentUid,
    );
    _foodDataSource = EgyptianFoodLocalDataSource(
      widget.storage,
      cloudSync: widget.cloudSync,
      uidProvider: _currentUid,
    );
    _smartAltDataSource = SmartAlternativesLocalDataSource(
      widget.storage,
      cloudSync: widget.cloudSync,
      uidProvider: _currentUid,
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(
          create: (_) => ThemeCubit(widget.storage),
        ),
        BlocProvider<AuthCubit>(
          create: (_) => AuthCubit(
            repository: _profileRepo,
            authGateway: widget.authGateway,
          )..checkSession(),
        ),
        BlocProvider<TdeeCalculatorCubit>(
          create: (_) => TdeeCalculatorCubit(repository: _profileRepo),
        ),
        BlocProvider<AiScannerCubit>(
          create: (_) => AiScannerInjection.createCubit(
            config: widget.config,
            dio: _dio,
            geminiDataSource: widget.geminiDataSource,
          ),
        ),
        BlocProvider<FoodSearchCubit>(
          create: (_) => FoodSearchCubit(
            dataSource: _foodDataSource,
            remoteDataSource: widget.globalFoodRemoteDataSource,
          ),
        ),
        BlocProvider<DailyDiaryCubit>(
          create: (_) => DailyDiaryCubit(repository: _diaryRepo)..loadInitial(),
        ),
        BlocProvider<SmartAlternativeCubit>(
          create: (_) =>
              SmartAlternativeCubit(dataSource: _smartAltDataSource)
                ..loadFavorites(),
        ),
        BlocProvider<MealRecommendationCubit>(
          create: (_) => MealRecommendationCubit(),
        ),
        BlocProvider<AnalyticsCubit>(
          create: (_) => AnalyticsCubit(
            storage: widget.storage,
            cloudSync: widget.cloudSync,
            uidProvider: _currentUid,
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
      child: _CrossModuleSyncListener(child: widget.child),
    );
  }
}

class _CrossModuleSyncListener extends StatefulWidget {
  const _CrossModuleSyncListener({required this.child});

  final Widget child;

  @override
  State<_CrossModuleSyncListener> createState() =>
      _CrossModuleSyncListenerState();
}

class _CrossModuleSyncListenerState extends State<_CrossModuleSyncListener> {
  bool _hadAuthenticatedSession = false;
  String? _activeUid;
  String? _realtimeUid;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final authState = context.read<AuthCubit>().state;
      if (authState is AuthAuthenticated) {
        _handleAuthenticated(context, authState);
      }
    });
  }

  void _resetAllUserCubits(BuildContext ctx) {
    ctx.read<AuthCubit>().stopProfileRealtimeSync();
    ctx.read<DailyDiaryCubit>().resetForSignedOutUser();
    ctx.read<AnalyticsCubit>().resetForSignedOutUser();
    ctx.read<SmartAlternativeCubit>().resetForSignedOutUser();
    ctx.read<FoodSearchCubit>().resetForSignedOutUser();
  }

  void _handleAuthenticated(BuildContext ctx, AuthAuthenticated state) {
    final uid = state.uid;
    final isAccountSwitch = _activeUid != null && _activeUid != uid;
    _hadAuthenticatedSession = true;
    _activeUid = uid;
    if (isAccountSwitch) {
      _realtimeUid = null;
      _resetAllUserCubits(ctx);
    }

    ctx.read<TdeeCalculatorCubit>().loadFromProfile(state.profile);

    if (uid != null && uid.isNotEmpty && _realtimeUid != uid) {
      _realtimeUid = uid;
      ctx.read<AuthCubit>().startProfileRealtimeSync(uid);
      ctx.read<DailyDiaryCubit>()
        ..loadInitial(forceRemoteSync: true)
        ..startRealtimeSync(uid);
      ctx.read<SmartAlternativeCubit>()
        ..loadFavorites()
        ..startRealtimeSync(uid);
      ctx.read<AnalyticsCubit>()
        ..loadWeightHistory()
        ..startRealtimeSync(uid);
      ctx.read<FoodSearchCubit>()
        ..reloadForCurrentUser()
        ..startRealtimeSync(uid);
    } else if (uid == null || uid.isEmpty) {
      ctx.read<DailyDiaryCubit>().loadInitial(forceRemoteSync: true);
      ctx.read<SmartAlternativeCubit>().loadFavorites();
      ctx.read<AnalyticsCubit>().loadWeightHistory();
      ctx.read<FoodSearchCubit>().reloadForCurrentUser();
    }
    _syncModules(ctx);
  }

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
            if (state is AuthUnauthenticated) {
              if (_hadAuthenticatedSession) {
                _hadAuthenticatedSession = false;
                _activeUid = null;
                _realtimeUid = null;
                _resetAllUserCubits(ctx);
                _syncModules(ctx);
              }
              return;
            }

            if (state is AuthAuthenticated) {
              _handleAuthenticated(ctx, state);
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
      child: widget.child,
    );
  }
}
