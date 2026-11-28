import 'dart:typed_data';

import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../../domain/entities/scanner_mode.dart';

/// State hierarchy for [AiScannerCubit] covering:
/// Initial, Capturing, AnalyzingImage, SuccessWithIngredients, and Error.
sealed class AiScannerState extends Equatable {
  const AiScannerState({required this.mode});

  final ScannerMode mode;

  @override
  List<Object?> get props => [mode];
}

class AiScannerInitial extends AiScannerState {
  const AiScannerInitial({super.mode = ScannerMode.aiMealVision});
}

class AiScannerCapturing extends AiScannerState {
  const AiScannerCapturing({required super.mode});
}

class AiScannerAnalyzingImage extends AiScannerState {
  const AiScannerAnalyzingImage({
    required super.mode,
    this.previewImageBytes,
    this.barcode,
    this.statusMessage = 'جاري تحليل الصورة بالذكاء الاصطناعي...',
  });

  final Uint8List? previewImageBytes;
  final String? barcode;
  final String statusMessage;

  @override
  List<Object?> get props => [mode, previewImageBytes, barcode, statusMessage];
}

class AiScannerSuccessWithIngredients extends AiScannerState {
  const AiScannerSuccessWithIngredients({
    required super.mode,
    required this.meal,
  });

  final AnalyzedMealEntity meal;

  @override
  List<Object?> get props => [mode, meal];
}

class AiScannerError extends AiScannerState {
  const AiScannerError({
    required super.mode,
    required this.message,
    required this.errorType,
    this.lastImageBytes,
  });

  final String message;
  final AiScannerErrorType errorType;
  final Uint8List? lastImageBytes;

  @override
  List<Object?> get props => [mode, message, errorType, lastImageBytes];
}
