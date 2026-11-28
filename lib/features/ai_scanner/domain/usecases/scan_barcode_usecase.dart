import '../../../../core/errors/failures.dart';
import '../entities/analyzed_meal_entity.dart';
import '../repositories/ai_scanner_repository.dart';

class ScanBarcodeUseCase {
  const ScanBarcodeUseCase(this._repository);

  final AiScannerRepository _repository;

  Future<Result<AnalyzedMealEntity>> call(String rawBarcode) async {
    final sanitized = rawBarcode.trim().replaceAll(RegExp(r'\s+'), '');
    if (sanitized.isEmpty || sanitized.length < 4) {
      return const ResultFailure(
        ProductNotFoundFailure('رمز الباركود غير صالح. يرجى مسحه مرة أخرى.'),
      );
    }
    return _repository.fetchProductByBarcode(sanitized);
  }
}
