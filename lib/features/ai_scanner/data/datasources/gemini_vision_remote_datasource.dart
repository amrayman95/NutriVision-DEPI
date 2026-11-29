import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/gemini_meal_response_model.dart';

abstract interface class GeminiVisionRemoteDataSource {
  Future<({GeminiMealResponseModel model, bool isDemo})> analyzeMealImage(
    Uint8List compressedJpegBytes,
  );
}

/// Calls Gemini 3.8 Flash via the Interactions REST API with Base64 inline
/// JPEG bytes and a strict JSON schema response_format.
class GeminiVisionRemoteDataSourceImpl implements GeminiVisionRemoteDataSource {
  const GeminiVisionRemoteDataSourceImpl({
    required Dio dio,
    required AppConfig config,
    String Function()? apiKeyProvider,
  }) : this._(
          dio: dio,
          config: config,
          apiKeyProvider: apiKeyProvider,
        );

  const GeminiVisionRemoteDataSourceImpl._({
    required this._dio,
    required this._config,
    required this._apiKeyProvider,
  });

  final Dio _dio;
  final AppConfig _config;
  final String Function()? _apiKeyProvider;

  static const String _nutritionPrompt = '''
أنت خبير تغذية دقيق. حلل صورة الوجبة المرفقة واستخرج قائمة بجميع المكونات الغذائية الظاهرة فيها.
القواعد:
1. إذا لم تحتوي الصورة على طعام أو كانت مشوشة جداً بحيث يتعذر التمييز، اجعل is_food = false واذكر السبب في error_reason_ar باللغة العربية.
2. اكتب أسماء الوجبة والمكونات بالعربية الواضحة (مثل: أرز أبيض مطبوخ، صدور دجاج مشوية، سلطة خضراء).
3. قدّر الوزن بالجرام لكل مكون (estimated_grams) بدقة واقعية حسب حجم الطبق.
4. أعطِ القيم الغذائية لكل 100 جرام (calories_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g).
''';

  static final Map<String, dynamic> _responseSchema = {
    'type': 'object',
    'properties': {
      'is_food': {
        'type': 'boolean',
        'description': 'True if the image clearly depicts edible food.',
      },
      'meal_name_ar': {
        'type': 'string',
        'description': 'Short Arabic summary title of the meal.',
      },
      'error_reason_ar': {
        'type': 'string',
        'description': 'Arabic reason if image is not food or unclear.',
      },
      'ingredients': {
        'type': 'array',
        'items': {
          'type': 'object',
          'properties': {
            'name_ar': {'type': 'string'},
            'name_en': {'type': 'string'},
            'estimated_grams': {'type': 'number'},
            'calories_per_100g': {'type': 'number'},
            'protein_per_100g': {'type': 'number'},
            'carbs_per_100g': {'type': 'number'},
            'fats_per_100g': {'type': 'number'},
            'confidence': {'type': 'number'},
          },
          'required': [
            'name_ar',
            'estimated_grams',
            'calories_per_100g',
            'protein_per_100g',
            'carbs_per_100g',
            'fats_per_100g',
          ],
        },
      },
    },
    'required': ['is_food', 'meal_name_ar', 'ingredients'],
  };

  @override
  Future<({GeminiMealResponseModel model, bool isDemo})> analyzeMealImage(
    Uint8List compressedJpegBytes,
  ) async {
    final activeApiKey =
        (_apiKeyProvider?.call() ?? _config.geminiApiKey).trim();
    if (activeApiKey.isEmpty) {
      if (_config.allowDemoFallback) {
        await Future<void>.delayed(const Duration(milliseconds: 900));
        return (model: _demoFallbackResponse(), isDemo: true);
      }
      throw const InvalidApiKeyException();
    }

    final base64Image = base64Encode(compressedJpegBytes);

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        _config.geminiInteractionsUrl,
        options: Options(
          headers: {
            'x-goog-api-key': activeApiKey,
            'Content-Type': 'application/json',
            'Api-Revision': _config.geminiApiRevision,
          },
        ),
        data: {
          'model': _config.geminiModel,
          'input': [
            {'type': 'text', 'text': _nutritionPrompt},
            {
              'type': 'image',
              'data': base64Image,
              'mime_type': 'image/jpeg',
            },
          ],
          'response_format': {
            'type': 'text',
            'mime_type': 'application/json',
            'schema': _responseSchema,
          },
        },
      );

      final rawJsonText = _extractTextFromInteractionResponse(response.data);
      final parsed = GeminiMealResponseModel.fromRawText(rawJsonText);
      return (model: parsed, isDemo: false);
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.connectionError) {
        throw const NetworkException();
      }
      final statusCode = e.response?.statusCode;
      if (statusCode == 401 || statusCode == 403) {
        throw const InvalidApiKeyException();
      }
      throw ServerException(
        'تعذر تحليل الصورة عبر Gemini API (رمز $statusCode).',
        statusCode,
      );
    } on FormatException {
      throw const ServerException('تعذر قراءة استجابة التحليل من الخادم.');
    }
  }

  String _extractTextFromInteractionResponse(Map<String, dynamic>? body) {
    if (body == null) {
      throw const ServerException('استجابة فارغة من خادم الذكاء الاصطناعي.');
    }

    final steps = body['steps'];
    if (steps is List) {
      for (final step in steps.reversed) {
        if (step is Map && step['type'] == 'model_output') {
          final content = step['content'];
          if (content is List) {
            for (final part in content) {
              if (part is Map &&
                  part['type'] == 'text' &&
                  part['text'] is String) {
                return part['text'] as String;
              }
            }
          }
        }
      }
    }

    // Fallback in case a proxy returns output_text directly.
    final directText = body['output_text'];
    if (directText is String && directText.isNotEmpty) {
      return directText;
    }

    throw const ServerException('لم يحتوي الرد على بيانات تحليل صالحة.');
  }

  GeminiMealResponseModel _demoFallbackResponse() {
    return const GeminiMealResponseModel(
      isFood: true,
      mealNameAr: 'أرز مع صدور دجاج مشوية وسلطة (معاينة)',
      ingredients: [
        GeminiIngredientModel(
          nameAr: 'صدور دجاج مشوية',
          nameEn: 'Grilled chicken breast',
          estimatedGrams: 150,
          caloriesPer100g: 165,
          proteinPer100g: 31,
          carbsPer100g: 0,
          fatsPer100g: 3.6,
          confidence: 0.94,
        ),
        GeminiIngredientModel(
          nameAr: 'أرز أبيض مطبوخ',
          nameEn: 'Cooked white rice',
          estimatedGrams: 180,
          caloriesPer100g: 130,
          proteinPer100g: 2.7,
          carbsPer100g: 28.2,
          fatsPer100g: 0.3,
          confidence: 0.91,
        ),
        GeminiIngredientModel(
          nameAr: 'سلطة خضراء طازجة',
          nameEn: 'Fresh green salad',
          estimatedGrams: 80,
          caloriesPer100g: 25,
          proteinPer100g: 1.2,
          carbsPer100g: 4.5,
          fatsPer100g: 0.3,
          confidence: 0.88,
        ),
      ],
    );
  }
}
