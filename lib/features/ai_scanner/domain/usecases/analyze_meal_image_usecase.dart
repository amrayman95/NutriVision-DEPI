import 'dart:typed_data';

import '../../../../core/errors/failures.dart';
import '../entities/analyzed_meal_entity.dart';
import '../repositories/ai_scanner_repository.dart';

class AnalyzeMealImageUseCase {
  const AnalyzeMealImageUseCase(this._repository);

  final AiScannerRepository _repository;

  Future<Result<AnalyzedMealEntity>> call(Uint8List rawImageBytes) async {
    if (rawImageBytes.isEmpty) {
      return const ResultFailure(
        ImageProcessingFailure('لم يتم التقاط صورة صالحة. يرجى المحاولة مرة أخرى.'),
      );
    }
    return _repository.analyzeMealImage(rawImageBytes);
  }
}
