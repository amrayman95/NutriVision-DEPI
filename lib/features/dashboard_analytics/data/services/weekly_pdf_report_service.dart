import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../auth_tdee/domain/entities/user_profile_entity.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';
import '../../domain/entities/weight_entry_entity.dart';

/// Generates an organized weekly nutrition & weight progress PDF report
/// ready to share with a coach or nutritionist (Module 6 - Marwan).
class WeeklyPdfReportService {
  const WeeklyPdfReportService();

  Future<Uint8List> buildReportBytes({
    required UserProfileEntity profile,
    required List<DailyLogEntity> weeklyLogs,
    required List<WeightEntryEntity> weightHistory,
  }) async {
    final doc = pw.Document();
    final avgCalories = weeklyLogs.isEmpty
        ? 0
        : weeklyLogs.fold<double>(0, (s, l) => s + l.totalCalories) /
            weeklyLogs.length;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              'NutriVision - Weekly Nutrition Progress Report',
              style: pw.TextStyle(
                fontSize: 20,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Text('Member: ${profile.email}'),
          pw.Text('Goal: ${profile.goal.name.toUpperCase()}'),
          pw.Text(
            'Daily Target: ${profile.targetCalories.round()} kcal '
            '(P: ${profile.targetProteinGrams.round()}g | '
            'C: ${profile.targetCarbsGrams.round()}g | '
            'F: ${profile.targetFatsGrams.round()}g)',
          ),
          pw.Text('7-Day Average Intake: ${avgCalories.round()} kcal/day'),
          pw.SizedBox(height: 16),
          pw.Text(
            'Daily Intake Breakdown',
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const [
              'Date',
              'Calories (kcal)',
              'Protein (g)',
              'Carbs (g)',
              'Fats (g)',
              'Water (ml)',
            ],
            data: weeklyLogs
                .map(
                  (log) => [
                    log.dateKey,
                    log.totalCalories.round().toString(),
                    log.totalProteinGrams.round().toString(),
                    log.totalCarbsGrams.round().toString(),
                    log.totalFatsGrams.round().toString(),
                    log.waterMl.toString(),
                  ],
                )
                .toList(),
          ),
          pw.SizedBox(height: 16),
          pw.Text(
            'Body Weight Log',
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 6),
          pw.TableHelper.fromTextArray(
            headers: const ['Date', 'Weight (kg)'],
            data: weightHistory.isEmpty
                ? const [
                    ['-', 'No weight logged yet'],
                  ]
                : weightHistory
                    .map(
                      (w) => [
                        w.date.toIso8601String().split('T').first,
                        w.weightKg.toStringAsFixed(1),
                      ],
                    )
                    .toList(),
          ),
        ],
      ),
    );

    return doc.save();
  }

  Future<String> exportToFile({
    required UserProfileEntity profile,
    required List<DailyLogEntity> weeklyLogs,
    required List<WeightEntryEntity> weightHistory,
  }) async {
    final bytes = await buildReportBytes(
      profile: profile,
      weeklyLogs: weeklyLogs,
      weightHistory: weightHistory,
    );
    final dir = await getApplicationDocumentsDirectory();
    final file = File(
      '${dir.path}/nutrivision_weekly_report_${DateTime.now().millisecondsSinceEpoch}.pdf',
    );
    await file.writeAsBytes(bytes);
    return file.path;
  }
}
