import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/services/image_compression_service.dart';
import '../data/datasources/gemini_vision_remote_datasource.dart';
import '../data/datasources/open_food_facts_remote_datasource.dart';
import '../data/repositories/ai_scanner_repository_impl.dart';
import '../domain/repositories/ai_scanner_repository.dart';
import '../domain/usecases/analyze_meal_image_usecase.dart';
import '../domain/usecases/scan_barcode_usecase.dart';
import '../presentation/cubit/ai_scanner_cubit.dart';

/// Self-contained Dependency Injection factory for Module 2 so the rest of the
/// NutriVision team can integrate it cleanly with get_it, Provider, or Bloc.
abstract final class AiScannerInjection {
  static AiScannerCubit createCubit({
    AppConfig config = const AppConfig(),
    Dio? dio,
    GeminiVisionRemoteDataSource? geminiDataSource,
    ImageCompressionService compressionService =
        const DartImageCompressionService(),
  }) {
    final sharedDio = dio ?? DioClient().dio;

    final resolvedGeminiDataSource = geminiDataSource ??
        GeminiVisionRemoteDataSourceImpl(
          dio: sharedDio,
          config: config,
        );

    final openFoodFactsDataSource = OpenFoodFactsRemoteDataSourceImpl(
      dio: sharedDio,
      config: config,
    );

    final AiScannerRepository repository = AiScannerRepositoryImpl(
      compressionService: compressionService,
      geminiDataSource: resolvedGeminiDataSource,
      openFoodFactsDataSource: openFoodFactsDataSource,
      config: config,
    );

    return AiScannerCubit(
      analyzeMealImageUseCase: AnalyzeMealImageUseCase(repository),
      scanBarcodeUseCase: ScanBarcodeUseCase(repository),
    );
  }
}
