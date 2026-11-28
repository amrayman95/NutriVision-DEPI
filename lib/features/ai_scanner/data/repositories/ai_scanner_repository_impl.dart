import 'dart:typed_data';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/services/image_compression_service.dart';
import '../../domain/entities/analyzed_meal_entity.dart';
import '../../domain/repositories/ai_scanner_repository.dart';
import '../datasources/gemini_vision_remote_datasource.dart';
import '../datasources/open_food_facts_remote_datasource.dart';

class AiScannerRepositoryImpl implements AiScannerRepository {
  const AiScannerRepositoryImpl({
    required ImageCompressionService compressionService,
    required GeminiVisionRemoteDataSource geminiDataSource,
    required OpenFoodFactsRemoteDataSource openFoodFactsDataSource,
    required AppConfig config,
  }) : this._(
          compressionService: compressionService,
          geminiDataSource: geminiDataSource,
          openFoodFactsDataSource: openFoodFactsDataSource,
          config: config,
        );

  const AiScannerRepositoryImpl._({
    required this._compressionService,
    required this._geminiDataSource,
    required this._openFoodFactsDataSource,
    required this._config,
  });

  final ImageCompressionService _compressionService;
  final GeminiVisionRemoteDataSource _geminiDataSource;
  final OpenFoodFactsRemoteDataSource _openFoodFactsDataSource;
  final AppConfig _config;

  @override
  Future<Result<AnalyzedMealEntity>> analyzeMealImage(
    Uint8List rawImageBytes,
  ) async {
    try {
      final compressedBytes = await _compressionService.compressImage(
        rawImageBytes,
        maxDimension: _config.maxImageDimension,
        quality: _config.jpegQuality,
      );

      final response = await _geminiDataSource.analyzeMealImage(compressedBytes);
      final entity = response.model.toEntity(
        imageBytes: compressedBytes,
        isDemoResult: response.isDemo,
      );
      return Success(entity);
    } on AppException catch (e) {
      return ResultFailure(_mapException(e));
    } catch (_) {
      return const ResultFailure(
        ServerFailure('حدث خطأ غير متوقع أثناء تحليل الوجبة. حاول مرة أخرى.'),
      );
    }
  }

  @override
  Future<Result<AnalyzedMealEntity>> fetchProductByBarcode(
    String barcode,
  ) async {
    try {
      final model =
          await _openFoodFactsDataSource.fetchProductByBarcode(barcode);
      return Success(model.toEntity());
    } on AppException catch (e) {
      return ResultFailure(_mapException(e));
    } catch (_) {
      return const ResultFailure(
        ServerFailure('حدث خطأ غير متوقع أثناء جلب بيانات المنتج.'),
      );
    }
  }

  Failure _mapException(AppException exception) {
    return switch (exception) {
      NetworkException() => NetworkFailure(exception.message),
      UnclearImageException() => UnclearImageFailure(exception.message),
      ProductNotFoundException() => ProductNotFoundFailure(exception.message),
      ImageProcessingException() => ImageProcessingFailure(exception.message),
      InvalidApiKeyException() => ServerFailure(exception.message),
      ServerException() => ServerFailure(exception.message),
    };
  }
}
