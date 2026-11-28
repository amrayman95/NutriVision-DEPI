import 'dart:typed_data';

import '../../../../core/errors/failures.dart';
import '../entities/analyzed_meal_entity.dart';

/// Repository contract for Module 2 (AI Meal Vision & Barcode Scanner).
abstract interface class AiScannerRepository {
  Future<Result<AnalyzedMealEntity>> analyzeMealImage(Uint8List rawImageBytes);

  Future<Result<AnalyzedMealEntity>> fetchProductByBarcode(String barcode);
}
