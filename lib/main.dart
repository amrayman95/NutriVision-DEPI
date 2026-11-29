import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'core/di/app_injection.dart';
import 'core/services/firebase_auth_service.dart';
import 'core/services/firestore_sync_service.dart';
import 'core/services/local_storage_service.dart';
import 'core/theme/app_theme.dart';
import 'features/auth_tdee/presentation/cubit/auth_cubit.dart';
import 'features/auth_tdee/presentation/screens/login_screen.dart';
import 'features/auth_tdee/presentation/screens/onboarding_stepper_screen.dart';
import 'features/auth_tdee/presentation/screens/splash_screen.dart';
import 'features/home_shell/main_shell_screen.dart';

const String _googleWebClientId =
    '208831401424-bh3eiubpntek339h1gvpo80pheavvdun.apps.googleusercontent.com';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('ar');
  final storage = await HiveLocalStorageService.init();

  var firebaseReady = false;
  try {
    await Firebase.initializeApp();
    firebaseReady = true;
  } catch (e) {
    debugPrint('Firebase init skipped/fallback: $e');
  }

  runApp(
    NutriVisionApp(
      storage: storage,
      authGateway: firebaseReady
          ? FirebaseAuthGateway(serverClientId: _googleWebClientId)
          : LocalFallbackAuthGateway(),
      cloudSync: firebaseReady
          ? FirestoreCloudSyncService()
          : const NoOpCloudSyncService(),
      connectivity: firebaseReady ? Connectivity() : null,
    ),
  );
}

class NutriVisionApp extends StatelessWidget {
  const NutriVisionApp({
    super.key,
    required this.storage,
    this.authGateway,
    this.cloudSync,
    this.connectivity,
    this.skipSplash = false,
  });

  final LocalStorageService storage;
  final AuthGateway? authGateway;
  final CloudSyncService? cloudSync;
  final Connectivity? connectivity;
  final bool skipSplash;

  @override
  Widget build(BuildContext context) {
    return AppProviders(
      storage: storage,
      authGateway: authGateway ?? LocalFallbackAuthGateway(),
      cloudSync: cloudSync ?? const NoOpCloudSyncService(),
      connectivity: connectivity,
      child: MaterialApp(
        title: 'NutriVision',
        debugShowCheckedModeBanner: false,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        theme: AppTheme.darkTheme,
        home: _AppEntryGate(skipSplash: skipSplash),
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
