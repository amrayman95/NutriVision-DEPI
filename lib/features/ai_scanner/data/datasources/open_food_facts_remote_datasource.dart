import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/open_food_facts_product_model.dart';

abstract interface class OpenFoodFactsRemoteDataSource {
  Future<OpenFoodFactsProductModel> fetchProductByBarcode(String barcode);
}

class OpenFoodFactsRemoteDataSourceImpl
    implements OpenFoodFactsRemoteDataSource {
  const OpenFoodFactsRemoteDataSourceImpl({
    required Dio dio,
    required AppConfig config,
  }) : this._(dio: dio, config: config);

  const OpenFoodFactsRemoteDataSourceImpl._({
    required this._dio,
    required this._config,
  });

  final Dio _dio;
  final AppConfig _config;

  @override
  Future<OpenFoodFactsProductModel> fetchProductByBarcode(
    String barcode,
  ) async {
    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '${_config.openFoodFactsBaseUrl}/api/v2/product/$barcode.json',
        queryParameters: const {
          'fields':
              'product_name,product_name_ar,brands,image_front_url,serving_quantity,product_quantity,nutriments',
        },
      );

      final data = response.data;
      if (data == null) {
        throw const ProductNotFoundException();
      }
      return OpenFoodFactsProductModel.fromJson(data, barcode: barcode);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw const ProductNotFoundException();
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      throw ServerException(
        'حدث خطأ أثناء البحث عن الباركود.',
        e.response?.statusCode,
      );
    }
  }
}
