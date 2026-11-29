import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutrivision/core/di/app_injection.dart';
import 'package:nutrivision/core/services/firebase_auth_service.dart';
import 'package:nutrivision/core/services/firestore_sync_service.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/core/theme/app_theme.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/screens/daily_diary_screen.dart';
import 'package:nutrivision/features/smart_alternatives/presentation/screens/smart_alternatives_screen.dart';

Widget _wrapTestPage(Widget child, InMemoryLocalStorageService storage) {
  return AppProviders(
    storage: storage,
    authGateway: LocalFallbackAuthGateway(),
    cloudSync: const NoOpCloudSyncService(),
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.darkTheme,
      home: child,
    ),
  );
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets(
      'Tapping recommended meal opens detail screen and heart toggles real Favorites',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = InMemoryLocalStorageService();
    await tester.pumpWidget(
      _wrapTestPage(const SmartAlternativesScreen(), storage),
    );
    await tester.pumpAndSettle();

    // Favorites starts empty (real, not demo)
    await tester.tap(find.text('المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('قائمة المفضلة فارغة حالياً'), findsOneWidget);

    // Return to Macro-Fit tab & tap first recommended meal card
    await tester.tap(find.text('آكل إيه دلوقتي؟'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('macro_fit_card_fit_chicken')));
    await tester.pumpAndSettle();

    // Inside FoodDetailsCalculatorScreen
    expect(find.byKey(const Key('gram_calc_calories')), findsOneWidget);
    await tester.tap(find.byKey(const Key('details_favorite_button')));
    await tester.pumpAndSettle();

    // Go back & confirm item now appears in Favorites tab
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('المفضلة'));
    await tester.pumpAndSettle();
    expect(find.text('صدور دجاج مشوية'), findsOneWidget);
  });

  testWidgets('DailyDiaryScreen visible delete button removes item and allows undo',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = InMemoryLocalStorageService();
    final todayKey = DailyDiaryRepository.formatDateKey(DateTime.now());
    final itemId = 'meal_${todayKey}_b1';
    await DailyDiaryRepository(storage).saveLog(
      DailyLogEntity(
        dateKey: todayKey,
        waterMl: 500,
        items: [
          LoggedMealItemEntity(
            id: itemId,
            nameAr: 'فول مدمس بالزيت الحار',
            slot: MealSlot.breakfast,
            weightGrams: 180,
            caloriesPer100g: 138,
            proteinPer100g: 7.6,
            carbsPer100g: 17.5,
            fatsPer100g: 4.2,
            loggedAt: DateTime.now(),
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      _wrapTestPage(const DailyDiaryScreen(), storage),
    );
    await tester.pumpAndSettle();

    expect(find.text('فول مدمس بالزيت الحار'), findsOneWidget);
    final deleteBtn = find.byKey(Key('delete_diary_item_$itemId'));
    expect(deleteBtn, findsOneWidget);

    await tester.tap(deleteBtn);
    await tester.pumpAndSettle();

    expect(find.text('فول مدمس بالزيت الحار'), findsNothing);
    expect(find.text('تراجع'), findsOneWidget);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.text('فول مدمس بالزيت الحار'), findsOneWidget);

    // Clear entire breakfast slot from header delete button + undo
    final clearSlotBtn = find.byKey(const Key('clear_slot_breakfast'));
    expect(clearSlotBtn, findsOneWidget);
    await tester.tap(clearSlotBtn);
    await tester.pumpAndSettle();
    expect(find.text('فول مدمس بالزيت الحار'), findsNothing);

    await tester.tap(find.text('تراجع'));
    await tester.pumpAndSettle();
    expect(find.text('فول مدمس بالزيت الحار'), findsOneWidget);
  });
}
