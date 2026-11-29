import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/auth_tdee/data/repositories/user_profile_repository.dart';
import 'package:nutrivision/features/auth_tdee/presentation/cubit/tdee_calculator_cubit.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/daily_diary/domain/entities/daily_log_entity.dart';
import 'package:nutrivision/features/daily_diary/presentation/cubit/daily_diary_cubit.dart';
import 'package:nutrivision/features/daily_diary/presentation/screens/daily_diary_screen.dart';

void main() {
  testWidgets('calendar tap selects date-specific diary data without sync UI', (
    tester,
  ) async {
    await initializeDateFormatting('ar');
    final storage = InMemoryLocalStorageService();
    final repository = DailyDiaryRepository(storage);
    final selectedDate = DateTime(2025, 3, 1);
    final previousDate = DateTime(2025, 2, 28);
    await repository.saveLog(_log(selectedDate, calories: 90, waterMl: 500));
    await repository.saveLog(_log(previousDate, calories: 240, waterMl: 1250));

    final diaryCubit = DailyDiaryCubit(repository: repository);
    await diaryCubit.loadInitial();
    await diaryCubit.selectDate(selectedDate);
    final tdeeCubit = TdeeCalculatorCubit(
      repository: UserProfileRepository(storage: storage),
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: diaryCubit),
          BlocProvider.value(value: tdeeCubit),
        ],
        child: const MaterialApp(
          locale: Locale('ar'),
          home: DailyDiaryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.sync), findsNothing);
    expect(find.text('المستهلك: 90 سعرة'), findsOneWidget);
    expect(
      find.byKey(const Key('daily_diary_calendar_slider')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(ValueKey<DateTime>(previousDate)));
    await tester.pumpAndSettle();

    expect(diaryCubit.state.selectedDate, previousDate);
    expect(find.text('المستهلك: 240 سعرة'), findsOneWidget);
    expect(diaryCubit.state.currentLog.waterMl, 1250);

    await tester.drag(
      find.byKey(const Key('daily_diary_calendar_slider')),
      const Offset(-64, 0),
    );
    await tester.pumpAndSettle();
    expect(diaryCubit.state.selectedDate, isNot(previousDate));

    await tester.drag(
      find.byKey(const Key('daily_diary_calendar_slider')),
      const Offset(64, 0),
    );
    await tester.pumpAndSettle();
    expect(diaryCubit.state.selectedDate, previousDate);

    await diaryCubit.close();
    await tdeeCubit.close();
  });
}

DailyLogEntity _log(
  DateTime date, {
  required double calories,
  required int waterMl,
}) {
  final dateKey = DailyDiaryRepository.formatDateKey(date);
  return DailyLogEntity(
    dateKey: dateKey,
    waterMl: waterMl,
    items: [
      LoggedMealItemEntity(
        id: dateKey,
        nameAr: 'اختبار',
        slot: MealSlot.lunch,
        weightGrams: 100,
        caloriesPer100g: calories,
        proteinPer100g: 10,
        carbsPer100g: 20,
        fatsPer100g: 5,
        loggedAt: date,
      ),
    ],
  );
}
