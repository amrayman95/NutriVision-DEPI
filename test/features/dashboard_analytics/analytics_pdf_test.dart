import 'package:flutter_test/flutter_test.dart';
import 'package:nutrivision/core/services/local_storage_service.dart';
import 'package:nutrivision/features/auth_tdee/domain/usecases/calculate_tdee_usecase.dart';
import 'package:nutrivision/features/auth_tdee/domain/entities/user_profile_entity.dart';
import 'package:nutrivision/features/daily_diary/data/repositories/daily_diary_repository.dart';
import 'package:nutrivision/features/dashboard_analytics/data/services/weekly_pdf_report_service.dart';
import 'package:nutrivision/features/dashboard_analytics/presentation/cubit/analytics_cubit.dart';

void main() {
  group('Module 6 Analytics & PDF Export', () {
    test('WeeklyPdfReportService generates valid PDF bytes and logs weight',
        () async {
      final storage = InMemoryLocalStorageService();
      final diaryRepo = DailyDiaryRepository(storage);
      final logs = await diaryRepo.loadAllLogs();

      final analyticsCubit = AnalyticsCubit(storage: storage);
      analyticsCubit.updateFromLogs(logs);
      expect(analyticsCubit.state.weeklyLogs, hasLength(7));
      expect(analyticsCubit.state.weightHistory, isEmpty);

      final profile = const CalculateTdeeUseCase()(
        name: 'مروان',
        email: 'marwan@nutrivision.app',
        gender: Gender.male,
        age: 24,
        heightCm: 180,
        weightKg: 76,
        targetWeightKg: 82,
        activityLevel: ActivityLevel.active,
        goal: FitnessGoal.bulking,
      );

      final emptyPdf = await const WeeklyPdfReportService().buildReportBytes(
        profile: profile,
        weeklyLogs: analyticsCubit.state.weeklyLogs,
        weightHistory: analyticsCubit.state.weightHistory,
      );
      expect(String.fromCharCodes(emptyPdf.take(4)), '%PDF');

      await analyticsCubit.logWeight(76.2);
      expect(analyticsCubit.state.weightHistory, hasLength(1));
      expect(analyticsCubit.state.weightHistory.first.weightKg, 76.2);

      final pdfBytes = await const WeeklyPdfReportService().buildReportBytes(
        profile: profile,
        weeklyLogs: analyticsCubit.state.weeklyLogs,
        weightHistory: analyticsCubit.state.weightHistory,
      );

      // PDF files start with "%PDF-" (bytes 0x25, 0x50, 0x44, 0x46)
      expect(pdfBytes.length, greaterThan(500));
      expect(String.fromCharCodes(pdfBytes.take(4)), '%PDF');

      await analyticsCubit.close();
    });
  });
}
