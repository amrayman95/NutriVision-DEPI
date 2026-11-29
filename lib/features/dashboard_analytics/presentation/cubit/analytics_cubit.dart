import 'dart:async';
import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint, listEquals;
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
            weightHistory: _loadRealWeights(_storage),
          ),
        );

  final LocalStorageService _storage;
  final CloudSyncService _cloudSync;
  final String? Function()? _uidProvider;
  final WeeklyPdfReportService _pdfService;
  StreamSubscription<List<WeightEntryEntity>>? _weightsSub;
  String? _watchingUid;

  /// Subscribes to live Cloud Firestore weight history updates for [uid].
  void startRealtimeSync(String uid) {
    if (uid.isEmpty || _watchingUid == uid) return;
    _weightsSub?.cancel();
    _watchingUid = uid;
    _weightsSub = _cloudSync.watchWeightEntries(uid).listen(
      (remote) async {
        final cleaned = remote
            .where((w) => !_legacySeedWeightIds.contains(w.id))
            .toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        final next = List<WeightEntryEntity>.unmodifiable(cleaned);
        await _storage.setString(
          _weightsKey,
          jsonEncode(next.map((e) => e.toJson()).toList()),
        );
        if (!isClosed && !listEquals(state.weightHistory, next)) {
          emit(state.copyWith(weightHistory: next));
        }
      },
      onError: (Object e) {
        debugPrint('[AnalyticsCubit] realtime weight sync error: $e');
      },
    );
  }

  void stopRealtimeSync() {
    _weightsSub?.cancel();
    _weightsSub = null;
    _watchingUid = null;
  }

  static const String _weightsKey = 'weight_history_v1';
  static const String _weightsCleanupKey = 'weight_history_seed_cleanup_v2';
  static const Set<String> _legacySeedWeightIds = {
    'w1',
    'w2',
    'w3',
    'w4',
    'w5',
    'w6',
  };

  static List<WeightEntryEntity> _loadRealWeights(
    LocalStorageService storage,
  ) {
    final raw = storage.getString(_weightsKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map(
            (e) => WeightEntryEntity.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .where((e) => !_legacySeedWeightIds.contains(e.id))
          .toList()
        ..sort((a, b) => a.date.compareTo(b.date));
      return List.unmodifiable(parsed);
    } catch (_) {
      return const [];
    }
  }

  Future<void> loadWeightHistory() async {
    var current = List<WeightEntryEntity>.from(_loadRealWeights(_storage));
    if (_storage.getString(_weightsCleanupKey) != 'true') {
      await _storage.setString(
        _weightsKey,
        jsonEncode(current.map((e) => e.toJson()).toList()),
      );
      await _storage.setString(_weightsCleanupKey, 'true');
    }

    final uid = _uidProvider?.call();
    if (uid != null && uid.isNotEmpty) {
      final remote = await _cloudSync.fetchWeightEntries(uid);
      if (remote.isNotEmpty) {
        final merged = <String, WeightEntryEntity>{
          for (final w in current) w.id: w,
          for (final w in remote)
            if (!_legacySeedWeightIds.contains(w.id)) w.id: w,
        };
        current = merged.values.toList()
          ..sort((a, b) => a.date.compareTo(b.date));
        await _storage.setString(
          _weightsKey,
          jsonEncode(current.map((e) => e.toJson()).toList()),
        );
      }
    }

    if (!isClosed) {
      emit(state.copyWith(weightHistory: List.unmodifiable(current)));
    }
  }

  void resetForSignedOutUser() {
    stopRealtimeSync();
    emit(const AnalyticsState(weeklyLogs: [], weightHistory: []));
  }

  @override
  Future<void> close() {
    stopRealtimeSync();
    return super.close();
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
      } catch (e) {
        debugPrint('[AnalyticsCubit] saveWeightEntry($uid) error: $e');
      }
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
