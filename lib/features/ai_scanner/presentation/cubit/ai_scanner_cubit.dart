import 'dart:typed_data';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/meal_ingredient_entity.dart';
import '../../domain/entities/scanner_mode.dart';
import '../../domain/usecases/analyze_meal_image_usecase.dart';
import '../../domain/usecases/scan_barcode_usecase.dart';
import 'ai_scanner_state.dart';

class AiScannerCubit extends Cubit<AiScannerState> {
  AiScannerCubit({
    required AnalyzeMealImageUseCase analyzeMealImageUseCase,
    required ScanBarcodeUseCase scanBarcodeUseCase,
  }) : this._(
          analyzeMealImageUseCase: analyzeMealImageUseCase,
          scanBarcodeUseCase: scanBarcodeUseCase,
        );

  AiScannerCubit._({
    required this._analyzeMealImageUseCase,
    required this._scanBarcodeUseCase,
  }) : super(const AiScannerInitial());

  final AnalyzeMealImageUseCase _analyzeMealImageUseCase;
  final ScanBarcodeUseCase _scanBarcodeUseCase;

  String? _inFlightBarcode;

  void switchMode(ScannerMode mode) {
    if (state.mode == mode && state is AiScannerInitial) return;
    _inFlightBarcode = null;
    emit(AiScannerInitial(mode: mode));
  }

  void startCapturing() {
    emit(AiScannerCapturing(mode: state.mode));
  }

  Future<void> analyzeMealBytes(Uint8List rawBytes) async {
    final currentMode = state.mode;
    emit(
      AiScannerAnalyzingImage(
        mode: currentMode,
        previewImageBytes: rawBytes,
        statusMessage: 'جاري ضغط الصورة وتحليل المكونات بالذكاء الاصطناعي...',
      ),
    );

    final result = await _analyzeMealImageUseCase(rawBytes);
    if (isClosed) return;

    result.fold(
      onFailure: (failure) => emit(
        AiScannerError(
          mode: currentMode,
          message: failure.message,
          errorType: failure.errorType,
          lastImageBytes: rawBytes,
        ),
      ),
      onSuccess: (meal) => emit(
        AiScannerSuccessWithIngredients(
          mode: currentMode,
          meal: meal,
        ),
      ),
    );
  }

  Future<void> scanBarcode(String rawBarcode) async {
    final sanitized = rawBarcode.trim();
    if (sanitized.isEmpty) return;
    // Prevent duplicate concurrent requests while camera fires frames.
    if (_inFlightBarcode == sanitized || state is AiScannerAnalyzingImage) {
      return;
    }

    _inFlightBarcode = sanitized;
    const targetMode = ScannerMode.barcodeScanner;
    emit(
      AiScannerAnalyzingImage(
        mode: targetMode,
        barcode: sanitized,
        statusMessage: 'جاري جلب البيانات الغذائية للمنتج...',
      ),
    );

    final result = await _scanBarcodeUseCase(sanitized);
    _inFlightBarcode = null;
    if (isClosed) return;

    result.fold(
      onFailure: (failure) => emit(
        AiScannerError(
          mode: targetMode,
          message: failure.message,
          errorType: failure.errorType,
        ),
      ),
      onSuccess: (meal) => emit(
        AiScannerSuccessWithIngredients(
          mode: targetMode,
          meal: meal,
        ),
      ),
    );
  }

  void updateIngredientWeight(String ingredientId, double newWeightGrams) {
    final currentState = state;
    if (currentState is! AiScannerSuccessWithIngredients) return;

    final updatedList = currentState.meal.ingredients.map((item) {
      if (item.id == ingredientId) {
        return item.copyWithWeight(newWeightGrams);
      }
      return item;
    }).toList(growable: false);

    emit(
      AiScannerSuccessWithIngredients(
        mode: currentState.mode,
        meal: currentState.meal.copyWith(ingredients: updatedList),
      ),
    );
  }

  void removeIngredient(String ingredientId) {
    final currentState = state;
    if (currentState is! AiScannerSuccessWithIngredients) return;

    final updatedList = currentState.meal.ingredients
        .where((item) => item.id != ingredientId)
        .toList(growable: false);

    emit(
      AiScannerSuccessWithIngredients(
        mode: currentState.mode,
        meal: currentState.meal.copyWith(ingredients: updatedList),
      ),
    );
  }

  void addManualIngredient(MealIngredientEntity ingredient) {
    final currentState = state;
    if (currentState is! AiScannerSuccessWithIngredients) return;

    final updatedList = [
      ...currentState.meal.ingredients,
      ingredient,
    ];

    emit(
      AiScannerSuccessWithIngredients(
        mode: currentState.mode,
        meal: currentState.meal.copyWith(ingredients: updatedList),
      ),
    );
  }

  Future<void> retryLastImage() async {
    final currentState = state;
    if (currentState is AiScannerError && currentState.lastImageBytes != null) {
      await analyzeMealBytes(currentState.lastImageBytes!);
    } else {
      resetToScanner();
    }
  }

  void reportCameraError(String message) {
    emit(
      AiScannerError(
        mode: state.mode,
        message: message,
        errorType: AiScannerErrorType.camera,
      ),
    );
  }

  void resetToScanner() {
    _inFlightBarcode = null;
    emit(AiScannerInitial(mode: state.mode));
  }
}
