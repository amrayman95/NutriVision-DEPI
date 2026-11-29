import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/di/app_injection.dart';
import 'core/network/dio_client.dart';
import 'core/services/ai_usage_quota_service.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/firestore_sync_service.dart';
import 'core/services/local_storage_service.dart';
import 'core/theme/app_colors.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/theme_cubit.dart';
import 'features/ai_scanner/data/datasources/firebase_ai_vision_remote_datasource.dart';
import 'features/ai_scanner/data/datasources/gemini_vision_remote_datasource.dart';
import 'features/auth_tdee/presentation/cubit/auth_cubit.dart';
import 'features/auth_tdee/presentation/screens/login_screen.dart';
import 'features/auth_tdee/presentation/screens/onboarding_stepper_screen.dart';
import 'features/auth_tdee/presentation/screens/splash_screen.dart';
import 'features/food_database/data/datasources/global_food_remote_datasource.dart';
import 'features/home_shell/main_shell_screen.dart';

const String _googleWebClientId =
    '208831401424-bh3eiubpntek339h1gvpo80pheavvdun.apps.googleusercontent.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final storage = await HiveLocalStorageService.init();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase init skipped/fallback: $e');
  }

  final aiQuota = AiUsageQuotaService(storage);

  runApp(
    NutriVisionApp(
      storage: storage,
      authGateway: firebaseReady
          ? FirebaseAuthGateway(serverClientId: _googleWebClientId)
          : LocalFallbackAuthGateway(),
      cloudSync: firebaseReady
          ? FirestoreCloudSyncService()
          : const NoOpCloudSyncService(),
      geminiDataSource: firebaseReady
          ? FirebaseAiVisionRemoteDataSource(quotaService: aiQuota)
          : null,
      globalFoodRemoteDataSource: GlobalFoodRemoteDataSourceImpl(
        dio: DioClient().dio,
        enableFirebaseAi: firebaseReady,
        quotaService: aiQuota,
      ),
    ),
  );
}

class NutriVisionApp extends StatelessWidget {
  const NutriVisionApp({
    super.key,
    required this.storage,
    this.authGateway,
    this.cloudSync,
    this.geminiDataSource,
    this.globalFoodRemoteDataSource,
    this.skipSplash = false,
  });

  final LocalStorageService storage;
  final AuthGateway? authGateway;
  final CloudSyncService? cloudSync;
  final GeminiVisionRemoteDataSource? geminiDataSource;
  final GlobalFoodRemoteDataSource? globalFoodRemoteDataSource;
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      storage: storage,
      authGateway: authGateway ?? LocalFallbackAuthGateway(),
      cloudSync: cloudSync ?? const NoOpCloudSyncService(),
      geminiDataSource: geminiDataSource,
      globalFoodRemoteDataSource: globalFoodRemoteDataSource,
      child: BlocBuilder<ThemeCubit, ThemeMode>(
        builder: (context, themeMode) {
          return MaterialApp(
            title: 'NutriVision',
            debugShowCheckedModeBanner: false,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: themeMode,
            home: _AppEntryGate(skipSplash: skipSplash),
          );
        },
      ),
    );
  }
}

class _AppEntryGate extends StatefulWidget {
  const _AppEntryGate({this.skipSplash = false});

  final bool skipSplash;

  @override
  State<_AppEntryGate> createState() => _AppEntryGateState();
}

class _AppEntryGateState extends State<_AppEntryGate> {
  late bool _splashDone = widget.skipSplash;

  @override
  Widget build(BuildContext context) {
    if (!_splashDone) {
      return SplashScreen(
        onCompleted: () => setState(() => _splashDone = true),
      );
    }

    return BlocBuilder<AuthCubit, AuthState>(
      builder: (context, state) {
        if (state is AuthInitial) {
          return Scaffold(
            backgroundColor: context.bgColor,
            body: const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        }
        if (state is AuthAuthenticated) {
          if (!state.profile.onboardingCompleted) {
            return OnboardingStepperScreen(
              onFinished: (savedProfile) {
                context.read<AuthCubit>().updateSessionProfile(savedProfile);
              },
            );
          }
          return const MainShellScreen();
        }
        return const LoginScreen();
      },
    );
  }
}
