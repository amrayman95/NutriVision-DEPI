import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/core/theme/app_colors.dart';
import 'package:nutrivision/core/theme/app_theme.dart';
import 'package:nutrivision/core/theme/theme_cubit.dart';
import 'package:nutrivision/core/widgets/theme_mode_selector.dart';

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
  });
}
