import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart' show debugPrint, debugPrintStack;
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
  List<Object?> get props => [
    selectedDate,
    currentLog,
    allLogs,
    isSyncing,
    isLoading,
  ];
}

class DailyDiaryCubit extends Cubit<DailyDiaryState> {
  DailyDiaryCubit({
    required DailyDiaryRepository repository,
    Stream<List<ConnectivityResult>>? connectivityChanges,
  }) : this._(repository: repository, connectivityChanges: connectivityChanges);

  DailyDiaryCubit._({
    required this._repository,
    required Stream<List<ConnectivityResult>>? connectivityChanges,
  }) : super(
         DailyDiaryState(
           selectedDate: _todayDate(),
           currentLog: DailyLogEntity.empty(
             DailyDiaryRepository.formatDateKey(_todayDate()),
           ),
           allLogs: const {},
           isLoading: true,
         ),
       ) {
    _connectivitySubscription = connectivityChanges?.listen(
      _onConnectivityChanged,
      onError: (Object error, StackTrace stackTrace) {
        debugPrint('Daily diary connectivity listener failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      },
    );
  }

  final DailyDiaryRepository _repository;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;
  Timer? _retryTimer;
  Future<void>? _syncInFlight;
  bool _syncRequested = false;
  int _retryAttempt = 0;

  static DateTime _todayDate() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  Future<void> loadInitial() async {
    await _repository.loadAllLogs();
    final all = await _repository.loadLocalLogs();
    if (isClosed) return;
    final key = DailyDiaryRepository.formatDateKey(state.selectedDate);
    emit(
      state.copyWith(
        allLogs: all,
        currentLog: all[key] ?? DailyLogEntity.empty(key),
        isLoading: false,
      ),
    );
    _startSync();
  }

  Future<void> selectDate(DateTime date) async {
    final normalized = DateTime(date.year, date.month, date.day);
    final key = DailyDiaryRepository.formatDateKey(normalized);
    final log = state.allLogs[key] ?? DailyLogEntity.empty(key);
    emit(state.copyWith(selectedDate: normalized, currentLog: log));
  }

  Future<void> shiftSelectedDateBy(int days) {
    final selectedDate = state.selectedDate;
    return selectDate(
      DateTime(selectedDate.year, selectedDate.month, selectedDate.day + days),
    );
  }

  Future<void> addFoodItem({
    required FoodItemEntity food,
    required double grams,
    required MealSlot slot,
  }) async {
    final item = LoggedMealItemEntity(
      id: 'log_${DateTime.now().microsecondsSinceEpoch}',
      nameAr: food.nameAr,
      slot: slot,
      weightGrams: grams.clamp(1.0, 5000.0),
      caloriesPer100g: food.caloriesPer100g,
      proteinPer100g: food.proteinPer100g,
      carbsPer100g: food.carbsPer100g,
      fatsPer100g: food.fatsPer100g,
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
            nameAr: ing.nameAr,
            slot: resolvedSlot,
            weightGrams: ing.weightGrams,
            caloriesPer100g: ing.caloriesPer100g,
            proteinPer100g: ing.proteinPer100g,
            carbsPer100g: ing.carbsPer100g,
            fatsPer100g: ing.fatsPer100g,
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

  Future<void> updateItemWeight(String itemId, double newGrams) async {
    final updatedItems = state.currentLog.items
        .map((item) {
          if (item.id == itemId) return item.copyWithWeight(newGrams);
          return item;
        })
        .toList(growable: false);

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

  Future<void> syncNow() {
    if (isClosed) return Future<void>.value();
    final inFlight = _syncInFlight;
    if (inFlight != null) return inFlight;

    _retryTimer?.cancel();
    _retryTimer = null;
    late final Future<void> operation;
    operation = _performSync().whenComplete(() {
      if (identical(_syncInFlight, operation)) {
        _syncInFlight = null;
        if (_syncRequested) {
          _syncRequested = false;
          _startSync();
        }
      }
    });
    _syncInFlight = operation;
    return operation;
  }

  Future<void> _performSync() async {
    emit(state.copyWith(isSyncing: true));
    try {
      final result = await _repository.syncPendingLogs();
      final all = await _repository.loadLocalLogs();
      if (isClosed) return;
      final key = DailyDiaryRepository.formatDateKey(state.selectedDate);
      emit(
        state.copyWith(
          allLogs: all,
          currentLog: all[key] ?? DailyLogEntity.empty(key),
          isSyncing: false,
        ),
      );
      if (result.shouldRetry) {
        _scheduleRetry();
      } else {
        _retryAttempt = 0;
      }
    } catch (error, stackTrace) {
      if (!isClosed) emit(state.copyWith(isSyncing: false));
      Error.throwWithStackTrace(error, stackTrace);
    }
  }

  void _onConnectivityChanged(List<ConnectivityResult> results) {
    if (!results.any((result) => result != ConnectivityResult.none)) return;
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
    _startSync();
  }

  void _startSync() {
    if (isClosed) return;
    if (_syncInFlight != null) {
      _syncRequested = true;
      return;
    }
    unawaited(
      syncNow().catchError((Object error, StackTrace stackTrace) {
        debugPrint('Daily diary sync attempt failed: $error');
        debugPrintStack(stackTrace: stackTrace);
      }),
    );
  }

  void _scheduleRetry() {
    if (isClosed || _retryTimer != null) return;
    final seconds = _retryAttempt >= 6 ? 300 : 5 * (1 << _retryAttempt);
    _retryAttempt++;
    _retryTimer = Timer(Duration(seconds: seconds), () {
      _retryTimer = null;
      _startSync();
    });
  }

  Future<void> _persistUpdatedLog(DailyLogEntity updatedLog) async {
    final pendingLog = updatedLog.copyWith(isPendingSync: true);
    final updatedAll = Map<String, DailyLogEntity>.from(state.allLogs)
      ..[pendingLog.dateKey] = pendingLog;
    emit(state.copyWith(currentLog: pendingLog, allLogs: updatedAll));
    await _repository.saveLog(pendingLog);
    if (isClosed) return;
    final all = await _repository.loadLocalLogs();
    if (isClosed) return;
    final key = DailyDiaryRepository.formatDateKey(state.selectedDate);
    emit(
      state.copyWith(
        allLogs: all,
        currentLog: all[key] ?? DailyLogEntity.empty(key),
      ),
    );
    _startSync();
  }

  MealSlot _defaultSlotForNow() {
    final hour = DateTime.now().hour;
    if (hour < 12) return MealSlot.breakfast;
    if (hour < 17) return MealSlot.lunch;
    if (hour < 22) return MealSlot.dinner;
    return MealSlot.snacks;
  }

  @override
  Future<void> close() async {
    _retryTimer?.cancel();
    await _connectivitySubscription?.cancel();
    await super.close();
  }
}
