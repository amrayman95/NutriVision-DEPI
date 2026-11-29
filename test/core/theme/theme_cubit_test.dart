import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/core/theme/app_colors.dart';
import 'package:nutrivision/core/theme/app_theme.dart';
import 'package:nutrivision/core/theme/theme_cubit.dart';
import 'package:nutrivision/core/widgets/single_input_dialog.dart';
import 'package:nutrivision/core/widgets/theme_mode_selector.dart';
import 'package:nutrivision/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('ThemeCubit & ThemeModeSelector', () {
    test('defaults to ThemeMode.system and persists changes across instances',
        () async {
      final storage = InMemoryLocalStorageService();
      final cubit = ThemeCubit(storage);

      expect(cubit.state, ThemeMode.system);

      await cubit.setThemeMode(ThemeMode.light);
      expect(cubit.state, ThemeMode.light);
      expect(ThemeCubit(storage).state, ThemeMode.light);

      await cubit.setThemeMode(ThemeMode.dark);
      expect(cubit.state, ThemeMode.dark);
      expect(ThemeCubit(storage).state, ThemeMode.dark);

      await cubit.setThemeMode(ThemeMode.system);
      expect(cubit.state, ThemeMode.system);
      expect(ThemeCubit(storage).state, ThemeMode.system);

      await cubit.close();
    });

    testWidgets(
      'ThemeModeSelector renders 3 options and switches between System, Light, and Dark',
      (tester) async {
        final storage = InMemoryLocalStorageService();
        final themeCubit = ThemeCubit(storage);
        addTearDown(themeCubit.close);

        await tester.pumpWidget(
          BlocProvider.value(
            value: themeCubit,
            child: BlocBuilder<ThemeCubit, ThemeMode>(
              builder: (context, mode) {
                return MaterialApp(
                  locale: const Locale('ar'),
                  theme: AppTheme.lightTheme,
                  darkTheme: AppTheme.darkTheme,
                  themeMode: mode,
                  home: const Directionality(
                    textDirection: TextDirection.rtl,
                    child: Scaffold(
                      body: Padding(
                        padding: EdgeInsets.all(16),
                        child: ThemeModeSelector(),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('theme_option_system')), findsOneWidget);
        expect(find.byKey(const Key('theme_option_light')), findsOneWidget);
        expect(find.byKey(const Key('theme_option_dark')), findsOneWidget);

        // Switch to Light Mode
        await tester.tap(find.byKey(const Key('theme_option_light')));
        await tester.pumpAndSettle();
        expect(themeCubit.state, ThemeMode.light);
        final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
        expect(Theme.of(tester.element(find.byType(ThemeModeSelector))).brightness,
            Brightness.light);
        expect(
          Theme.of(tester.element(find.byType(ThemeModeSelector)))
              .scaffoldBackgroundColor,
          AppColors.lightBackground,
        );
        expect(lightScaffold, isNotNull);

        // Switch to Dark Mode
        await tester.tap(find.byKey(const Key('theme_option_dark')));
        await tester.pumpAndSettle();
        expect(themeCubit.state, ThemeMode.dark);
        expect(Theme.of(tester.element(find.byType(ThemeModeSelector))).brightness,
            Brightness.dark);
        expect(
          Theme.of(tester.element(find.byType(ThemeModeSelector)))
              .scaffoldBackgroundColor,
          AppColors.background,
        );

        // Switch back to System
        await tester.tap(find.byKey(const Key('theme_option_system')));
        await tester.pumpAndSettle();
        expect(themeCubit.state, ThemeMode.system);
      },
    );

    testWidgets(
      'NutriVisionApp switches themes in bottom sheet and UserProfileScreen and logs out cleanly without _dependents assertion',
      (tester) async {
        tester.view.physicalSize = const Size(1080, 2340);
        tester.view.devicePixelRatio = 2.5;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final storage = InMemoryLocalStorageService();
        await tester
            .pumpWidget(NutriVisionApp(storage: storage, skipSplash: true));
        await tester.pumpAndSettle();

        // Log in & finish 3-step onboarding
        await tester.tap(find.byKey(const Key('login_submit_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('onboarding_next_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.text('ابدأ رحلتك الآن'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        // Open dashboard theme bottom sheet and cycle all 3 modes
        await tester.tap(find.byKey(const Key('dashboard_theme_button')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.tap(find.byKey(const Key('theme_option_light')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const Key('theme_option_dark')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.byKey(const Key('theme_option_system')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        // Dismiss bottom sheet cleanly
        await tester.tapAt(const Offset(20, 40));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        // Navigate to UserProfileScreen, toggle theme, and log out cleanly
        await tester.tap(find.byTooltip('الملف الشخصي'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        await tester.scrollUntilVisible(
          find.byKey(const Key('theme_option_light')),
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.tap(find.byKey(const Key('theme_option_light')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.byTooltip('تسجيل الخروج'));
        await tester.pumpAndSettle();

        expect(find.text('أهلاً بك في NutriVision'), findsOneWidget);
      },
    );

    testWidgets(
      'SingleInputDialog dismisses on outside barrier tap without _dependents assertion and returns confirmed input',
      (tester) async {
        String? captured;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            home: Builder(
              builder: (ctx) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      captured = await SingleInputDialog.show(
                        ctx,
                        title: 'إدخال الباركود يدوياً',
                        hintText: 'مثال: 3017620422003',
                        confirmLabel: 'بحث',
                        autofocus: true,
                      );
                    },
                    child: const Text('فتح'),
                  ),
                ),
              ),
            ),
          ),
        );

        // Open dialog and tap empty barrier space outside it
        await tester.tap(find.text('فتح'));
        await tester.pumpAndSettle();
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();
        expect(captured, isNull);

        // Open dialog again, enter text, and confirm
        await tester.tap(find.text('فتح'));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), ' 3017620422003 ');
        await tester.tap(find.text('بحث'));
        await tester.pumpAndSettle();
        expect(captured, '3017620422003');
      },
    );
  });
}
