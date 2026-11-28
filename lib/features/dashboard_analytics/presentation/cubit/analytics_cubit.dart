import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/services/firestore_sync_service.dart';
import '../../../../core/services/local_storage_service.dart';
import '../../../auth_tdee/domain/entities/user_profile_entity.dart';
import '../../../daily_diary/data/repositories/daily_diary_repository.dart';
import '../../../daily_diary/domain/entities/daily_log_entity.dart';
import '../../data/services/weekly_pdf_report_service.dart';
import '../../domain/entities/weight_entry_entity.dart';

class AnalyticsState extends Equatable {
  const AnalyticsState({
    required this.weeklyLogs,
    required this.weightHistory,
    this.isExportingPdf = false,
    this.lastExportedPdfPath,
  });

  final List<DailyLogEntity> weeklyLogs;
  final List<WeightEntryEntity> weightHistory;
  final bool isExportingPdf;
  final String? lastExportedPdfPath;

  AnalyticsState copyWith({
    List<DailyLogEntity>? weeklyLogs,
    List<WeightEntryEntity>? weightHistory,
    bool? isExportingPdf,
    String? lastExportedPdfPath,
  }) {
    return AnalyticsState(
      weeklyLogs: weeklyLogs ?? this.weeklyLogs,
      weightHistory: weightHistory ?? this.weightHistory,
      isExportingPdf: isExportingPdf ?? this.isExportingPdf,
      lastExportedPdfPath: lastExportedPdfPath ?? this.lastExportedPdfPath,
    );
  }

  @override
  List<Object?> get props => [
        weeklyLogs,
        weightHistory,
        isExportingPdf,
        lastExportedPdfPath,
      ];
}

class AnalyticsCubit extends Cubit<AnalyticsState> {
  AnalyticsCubit({
    required LocalStorageService storage,
    CloudSyncService cloudSync = const NoOpCloudSyncService(),
    String? Function()? uidProvider,
    WeeklyPdfReportService pdfService = const WeeklyPdfReportService(),
  }) : this._(
          storage: storage,
          cloudSync: cloudSync,
          uidProvider: uidProvider,
          pdfService: pdfService,
        );

  AnalyticsCubit._({
    required this._storage,
    required this._cloudSync,
    required this._uidProvider,
    required this._pdfService,
  }) : super(
          AnalyticsState(
            weeklyLogs: const [],
            weightHistory: _loadOrSeedWeights(_storage),
          ),
        );

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;
  final WeeklyPdfReportService _pdfService;

  static const String _weightsKey = 'weight_history_v1';

  static List<WeightEntryEntity> _loadOrSeedWeights(
    LocalStorageService storage,
  ) {
    final raw = storage.getString(_weightsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        return list
            .map(
              (e) => WeightEntryEntity.fromJson(
                Map<String, dynamic>.from(e as Map),
              ),
            )
            .toList(growable: false);
      } catch (_) {}
    }

    final now = DateTime.now();
    return [
      WeightEntryEntity(
        id: 'w1',
        date: now.subtract(const Duration(days: 35)),
        weightKg: 72.0,
      ),
      WeightEntryEntity(
        id: 'w2',
        date: now.subtract(const Duration(days: 28)),
        weightKg: 72.6,
      ),
      WeightEntryEntity(
        id: 'w3',
        date: now.subtract(const Duration(days: 21)),
        weightKg: 73.3,
      ),
      WeightEntryEntity(
        id: 'w4',
        date: now.subtract(const Duration(days: 14)),
        weightKg: 74.0,
      ),
      WeightEntryEntity(
        id: 'w5',
        date: now.subtract(const Duration(days: 7)),
        weightKg: 74.6,
      ),
      WeightEntryEntity(
        id: 'w6',
        date: now,
        weightKg: 75.0,
      ),
    ];
  }

  void updateFromLogs(Map<String, DailyLogEntity> allLogs) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final weekly = List.generate(7, (i) {
      final date = today.subtract(Duration(days: 6 - i));
      final key = DailyDiaryRepository.formatDateKey(date);
      return allLogs[key] ?? DailyLogEntity.empty(key);
    });
    emit(state.copyWith(weeklyLogs: weekly));
  }

  Future<void> logWeight(double weightKg) async {
    final clamped = weightKg.clamp(30.0, 250.0);
    final newEntry = WeightEntryEntity(
      id: 'w_${DateTime.now().microsecondsSinceEpoch}',
      date: DateTime.now(),
      weightKg: clamped,
    );
    final updated = [
      ...state.weightHistory,
      newEntry,
    ];
    emit(state.copyWith(weightHistory: updated));
    await _storage.setString(
      _weightsKey,
      jsonEncode(updated.map((e) => e.toJson()).toList()),
    );
    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      try {
        await _cloudSync.saveWeightEntry(uid, newEntry);
      } catch (_) {}
    }
  }

  Future<String> exportWeeklyPdf(UserProfileEntity profile) async {
    emit(state.copyWith(isExportingPdf: true));
    final path = await _pdfService.exportToFile(
      profile: profile,
      weeklyLogs: state.weeklyLogs,
      weightHistory: state.weightHistory,
    );
    emit(state.copyWith(isExportingPdf: false, lastExportedPdfPath: path));
    return path;
  }
}
