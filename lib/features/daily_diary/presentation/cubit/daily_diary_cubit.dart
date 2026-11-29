import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../ai_scanner/domain/entities/analyzed_meal_entity.dart';
import '../../../food_database/domain/entities/food_item_entity.dart';
import '../../data/repositories/daily_diary_repository.dart';
import '../../domain/entities/daily_log_entity.dart';

class DailyDiaryState extends Equatable {
  const DailyDiaryState({
    required this.selectedDate,
    required this.currentLog,
    required this.allLogs,
    this.isSyncing = false,
    this.isLoading = false,
  });

  final DateTime selectedDate;
  final DailyLogEntity currentLog;
  final Map<String, DailyLogEntity> allLogs;
  final bool isSyncing;
  final bool isLoading;

  int get streakDays {
    var streak = 0;
    final now = DateTime.now();
    var cursor = DateTime(now.year, now.month, now.day);
    for (var i = 0; i < 30; i++) {
      final key = DailyDiaryRepository.formatDateKey(cursor);
      final log = allLogs[key];
      if (log != null && log.items.isNotEmpty) {
        streak++;
        cursor = cursor.subtract(const Duration(days: 1));
      } else if (i == 0) {
        cursor = cursor.subtract(const Duration(days: 1));
      } else {
        break;
      }
    }
    return streak;
  }

  DailyDiaryState copyWith({
    DateTime? selectedDate,
    DailyLogEntity? currentLog,
    Map<String, DailyLogEntity>? allLogs,
    bool? isSyncing,
    bool? isLoading,
  }) {
    return DailyDiaryState(
      selectedDate: selectedDate ?? this.selectedDate,
      currentLog: currentLog ?? this.currentLog,
      allLogs: allLogs ?? this.allLogs,
      isSyncing: isSyncing ?? this.isSyncing,
      isLoading: isLoading ?? this.isLoading,
    );
  }

  @override
  List<Object?> get props =>
      [selectedDate, currentLog, allLogs, isSyncing, isLoading];
}

class DailyDiaryCubit extends Cubit<DailyDiaryState> {
  DailyDiaryCubit({required DailyDiaryRepository repository})
      : this._(repository: repository);

  DailyDiaryCubit._({required this._repository})
      : super(
          DailyDiaryState(
            selectedDate: _todayDate(),
            currentLog: DailyLogEntity.empty(
              DailyDiaryRepository.formatDateKey(_todayDate()),
            ),
            allLogs: const {},
            isLoading: true,
          ),
        );

  final DailyDiaryRepository _repository;
  StreamSubscription<Map<String, DailyLogEntity>>? _logsSub;
  String? _watchingUid;

  /// Subscribes to live Cloud Firestore diary changes for [uid].
  void startRealtimeSync(String uid) {
    if (uid.isEmpty || _watchingUid == uid) return;
    _logsSub?.cancel();
    _watchingUid = uid;
    _logsSub = _repository.watchRemoteLogs(uid).listen(
      (remoteLogs) async {
        final merged = await _repository.applyRemoteSnapshot(uid, remoteLogs);
        if (isClosed) return;
        final key = DailyDiaryRepository.formatDateKey(state.selectedDate);
        emit(
          state.copyWith(
            allLogs: merged,
            currentLog: merged[key] ?? DailyLogEntity.empty(key),
            isLoading: false,
          ),
        );
      },
      onError: (Object e) {
        debugPrint('[DailyDiaryCubit] realtime sync error: $e');
      },
    );
  }

  void stopRealtimeSync() {
    _logsSub?.cancel();
    _logsSub = null;
    _watchingUid = null;
  }

  static DateTime _todayDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> loadInitial({bool forceRemoteSync = false}) async {
    final all = await _repository.loadAllLogs(
      forceRemoteSync: forceRemoteSync,
    );
    if (isClosed) return;
    final key = DailyDiaryRepository.formatDateKey(state.selectedDate);
    emit(
      state.copyWith(
        allLogs: all,
        currentLog: all[key] ?? DailyLogEntity.empty(key),
        isLoading: false,
      ),
    );
  }

  /// Resets in-memory state and repository sync tracking after logout.
  void resetForSignedOutUser() {
    stopRealtimeSync();
    _repository.resetCache();
    final today = _todayDate();
    final key = DailyDiaryRepository.formatDateKey(today);
    emit(
      DailyDiaryState(
        selectedDate: today,
        currentLog: DailyLogEntity.empty(key),
        allLogs: const {},
        isLoading: false,
      ),
    );
  }

  @override
  Future<void> close() {
    stopRealtimeSync();
    return super.close();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final key = DailyDiaryRepository.formatDateKey(normalized);
    final log = state.allLogs[key] ?? DailyLogEntity.empty(key);
    emit(state.copyWith(selectedDate: normalized, currentLog: log));
  }

  static String _safeMealName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'وجبة';
    return trimmed.length <= 150 ? trimmed : trimmed.substring(0, 150);
  }

  Future<void> addFoodItem({
    required FoodItemEntity food,
    required double grams,
    required MealSlot slot,
  }) async {
    final item = LoggedMealItemEntity(
      id: 'log_${DateTime.now().microsecondsSinceEpoch}',
      nameAr: _safeMealName(food.nameAr),
      slot: slot,
      weightGrams: grams.clamp(1.0, 5000.0),
      caloriesPer100g: food.caloriesPer100g.clamp(0.0, 2000.0),
      proteinPer100g: food.proteinPer100g.clamp(0.0, 100.0),
      carbsPer100g: food.carbsPer100g.clamp(0.0, 100.0),
      fatsPer100g: food.fatsPer100g.clamp(0.0, 100.0),
      loggedAt: DateTime.now(),
    );
    await addLoggedItem(item);
  }

  Future<void> addAnalyzedMeal(
    AnalyzedMealEntity meal, {
    MealSlot? slot,
  }) async {
    final resolvedSlot = slot ?? _defaultSlotForNow();
    final newItems = meal.ingredients
        .map(
          (ing) => LoggedMealItemEntity(
            id: 'ai_${ing.id}_${DateTime.now().microsecondsSinceEpoch}',
            nameAr: _safeMealName(ing.nameAr),
            slot: resolvedSlot,
            weightGrams: ing.weightGrams.clamp(1.0, 5000.0),
            caloriesPer100g: ing.caloriesPer100g.clamp(0.0, 2000.0),
            proteinPer100g: ing.proteinPer100g.clamp(0.0, 100.0),
            carbsPer100g: ing.carbsPer100g.clamp(0.0, 100.0),
            fatsPer100g: ing.fatsPer100g.clamp(0.0, 100.0),
            loggedAt: DateTime.now(),
          ),
        )
        .toList(growable: false);

    final updatedLog = state.currentLog.copyWith(
      items: [...state.currentLog.items, ...newItems],
      isPendingSync: true,
    );
    await _persistUpdatedLog(updatedLog);
  }

  Future<void> addLoggedItem(LoggedMealItemEntity item) async {
    final updatedLog = state.currentLog.copyWith(
      items: [...state.currentLog.items, item],
      isPendingSync: true,
    );
    await _persistUpdatedLog(updatedLog);
  }

  Future<void> addLoggedItems(List<LoggedMealItemEntity> items) async {
    if (items.isEmpty) return;
    final updatedLog = state.currentLog.copyWith(
      items: [...state.currentLog.items, ...items],
      isPendingSync: true,
    );
    await _persistUpdatedLog(updatedLog);
  }

  Future<void> clearSlot(MealSlot slot) async {
    final updatedItems = state.currentLog.items
        .where((item) => item.slot != slot)
        .toList(growable: false);
    await _persistUpdatedLog(
      state.currentLog.copyWith(items: updatedItems, isPendingSync: true),
    );
  }

  Future<void> updateItemWeight(String itemId, double newGrams) async {
    final updatedItems = state.currentLog.items.map((item) {
      if (item.id == itemId) return item.copyWithWeight(newGrams);
      return item;
    }).toList(growable: false);

    await _persistUpdatedLog(
      state.currentLog.copyWith(items: updatedItems, isPendingSync: true),
    );
  }

  Future<void> removeItem(String itemId) async {
    final updatedItems = state.currentLog.items
        .where((item) => item.id != itemId)
        .toList(growable: false);

    await _persistUpdatedLog(
      state.currentLog.copyWith(items: updatedItems, isPendingSync: true),
    );
  }

  Future<void> addWater(int deltaMl) async {
    final nextWater = (state.currentLog.waterMl + deltaMl).clamp(0, 8000);
    await _persistUpdatedLog(
      state.currentLog.copyWith(waterMl: nextWater, isPendingSync: true),
    );
  }

  Future<bool> syncNow() async {
    emit(state.copyWith(isSyncing: true));
    await _repository.markAllSynced();
    final all = await _repository.loadAllLogs(
      seedIfEmpty: false,
      forceRemoteSync: true,
    );
    if (isClosed) return false;
    final key = state.currentLog.dateKey;
    final resolvedCurrent =
        all[key] ?? state.currentLog.copyWith(isPendingSync: false);
    emit(
      state.copyWith(
        allLogs: all,
        currentLog: resolvedCurrent,
        isSyncing: false,
      ),
    );
    return !resolvedCurrent.isPendingSync;
  }

  Future<void> _persistUpdatedLog(DailyLogEntity updatedLog) async {
    final updatedAll = Map<String, DailyLogEntity>.from(state.allLogs)
      ..[updatedLog.dateKey] = updatedLog;
    emit(state.copyWith(currentLog: updatedLog, allLogs: updatedAll));
    final synced = await _repository.saveLog(updatedLog);
    if (synced && !isClosed && state.allLogs[updatedLog.dateKey] == updatedLog) {
      final confirmed = updatedLog.copyWith(isPendingSync: false);
      final latestAll = Map<String, DailyLogEntity>.from(state.allLogs)
        ..[confirmed.dateKey] = confirmed;
      emit(
        state.copyWith(
          currentLog: state.currentLog.dateKey == confirmed.dateKey
              ? confirmed
              : state.currentLog,
          allLogs: latestAll,
        ),
      );
    }
  }

  MealSlot _defaultSlotForNow() {
    final hour = DateTime.now().hour;
    if (hour < 12) return MealSlot.breakfast;
    if (hour < 17) return MealSlot.lunch;
    if (hour < 22) return MealSlot.dinner;
    return MealSlot.snacks;
  }
}
