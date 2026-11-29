import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/main.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  testWidgets('Full NutriVision app logs in, finishes onboarding, and navigates tabs without overflow',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final storage = InMemoryLocalStorageService();
    await tester.pumpWidget(NutriVisionApp(storage: storage, skipSplash: true));
    await tester.pumpAndSettle();

    // 1. Module 1: LoginScreen renders & authenticates
    expect(find.text('أهلاً بك في NutriVision'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('login_email_input')),
      'tester@nutrivision.app',
    );
    await tester.enterText(
      find.byKey(const Key('login_password_input')),
      'secret123',
    );
    await tester.tap(find.byKey(const Key('login_submit_button')));
    await tester.pumpAndSettle();

    // 2. Module 1: Onboarding Stepper (3 steps -> Result -> MainShell)
    expect(find.text('اختر النوع والسن'), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding_next_button')));
    await tester.pumpAndSettle();

    expect(find.text('هدف السعرات اليومي'), findsOneWidget);
    await tester.tap(find.text('ابدأ رحلتك الآن'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // 3. Module 6: HomeDashboardScreen
    expect(find.text('سعرة متبقية'), findsOneWidget);

    // 4. Module 4: Navigate to DailyDiaryScreen
    await tester.tap(find.text('اليوميات'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('متتبع شرب المياه'), findsOneWidget);

    // 5. Module 3: Navigate to FoodSearchScreen
    await tester.tap(find.text('الأطعمة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('قاعدة بيانات الأكلات'), findsOneWidget);

    // 6. Module 5: Navigate to SmartAlternativesScreen
    await tester.tap(find.text('البدائل'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('آكل إيه دلوقتي؟'), findsOneWidget);
  });
}
