import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_ai/firebase_ai.dart' hide ServerException;

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/ai_usage_quota_service.dart';
import '../models/gemini_meal_response_model.dart';
import 'gemini_vision_remote_datasource.dart';

/// Zero-config Vision AI data source powered by Firebase AI Logic
/// (`FirebaseAI.googleAI`) so every end user can analyze meals out of the box
/// without entering any personal Gemini API key.
class FirebaseAiVisionRemoteDataSource
    implements GeminiVisionRemoteDataSource {
  const FirebaseAiVisionRemoteDataSource({
    AppConfig config = const AppConfig(),
    AiUsageQuotaService? quotaService,
    Future<String?> Function(Uint8List jpegBytes)? generateJsonOverride,
  }) : this._(
          config: config,
          quotaService: quotaService,
          generateJsonOverride: generateJsonOverride,
        );

  const FirebaseAiVisionRemoteDataSource._({
    required this._config,
    required this._quotaService,
    required this._generateJsonOverride,
  });

  final AppConfig _config;
  final AiUsageQuotaService? _quotaService;
  final Future<String?> Function(Uint8List jpegBytes)? _generateJsonOverride;

  static const String _nutritionPrompt = '''
أنت خبير تغذية دقيق. حلل صورة الوجبة المرفقة واستخرج قائمة بجميع المكونات الغذائية الظاهرة فيها.
القواعد:
1. إذا لم تحتوي الصورة على طعام أو كانت مشوشة جداً بحيث يتعذر التمييز، اجعل is_food = false واذكر السبب في error_reason_ar باللغة العربية.
2. اكتب أسماء الوجبة والمكونات بالعربية الواضحة (مثل: أرز أبيض مطبوخ، صدور دجاج مشوية، سلطة خضراء).
3. قدّر الوزن بالجرام لكل مكون (estimated_grams) بدقة واقعية حسب حجم الطبق.
4. أعطِ القيم الغذائية لكل 100 جرام (calories_per_100g, protein_per_100g, carbs_per_100g, fats_per_100g).
''';

  static Schema _buildResponseSchema() {
    return Schema.object(
      properties: {
        'is_food': Schema.boolean(
          description: 'True if the image clearly depicts edible food.',
        ),
        'meal_name_ar': Schema.string(
          description: 'Short Arabic summary title of the meal.',
        ),
        'error_reason_ar': Schema.string(
          description: 'Arabic reason if image is not food or unclear.',
          nullable: true,
        ),
        'ingredients': Schema.array(
          items: Schema.object(
            properties: {
              'name_ar': Schema.string(),
              'name_en': Schema.string(nullable: true),
              'estimated_grams': Schema.number(),
              'calories_per_100g': Schema.number(),
              'protein_per_100g': Schema.number(),
              'carbs_per_100g': Schema.number(),
              'fats_per_100g': Schema.number(),
              'confidence': Schema.number(nullable: true),
            },
            optionalProperties: const ['name_en', 'confidence'],
          ),
        ),
      },
      optionalProperties: const ['error_reason_ar'],
    );
  }

  @override
  Future<({GeminiMealResponseModel model, bool isDemo})> analyzeMealImage(
    Uint8List compressedJpegBytes,
  ) async {
    try {
      _quotaService?.ensureQuotaAvailable();

      final rawText = _generateJsonOverride != null
          ? await _generateJsonOverride(compressedJpegBytes)
          : await _generateViaFirebaseAi(compressedJpegBytes);

      if (rawText == null || rawText.trim().isEmpty) {
        throw const ServerException(
          'لم يرجع خادم الذكاء الاصطناعي بيانات للوجبة. حاول التقاط صورة أوضح.',
        );
      }

      final parsed = GeminiMealResponseModel.fromRawText(rawText);
      await _quotaService?.consumeOne();
      return (model: parsed, isDemo: false);
    } on AppException {
      rethrow;
    } on ServiceApiNotEnabled {
      throw const ServerException(
        'خدمة Firebase AI Logic غير مفعلة بعد على المشروع. فعّلها من لوحة تحكم Firebase ثم أعد المحاولة.',
      );
    } on QuotaExceeded {
      throw const ServerException(
        'تم تجاوز الحد المؤقت لطلبات الذكاء الاصطناعي. حاول مرة أخرى بعد قليل.',
      );
    } on FirebaseAIException catch (e) {
      if (e.message.toLowerCase().contains('app check')) {
        throw const ServerException(
          'خدمة App Check مفعّلة إجبارياً على Firebase AI Logic. افتح Firebase Console → App Check → Firebase AI Logic → Set up واختر Unenforced (monitoring only) ثم Save.',
        );
      }
      throw ServerException(
        'تعذر تحليل الصورة بالذكاء الاصطناعي: ${e.message}',
      );
    } on SocketException {
      throw const NetworkException(
        'تعذر الاتصال بالإنترنت. تحقق من الشبكة وحاول مرة أخرى.',
      );
    } on TimeoutException {
      throw const NetworkException(
        'انتهت مهلة تحليل الصورة. تحقق من اتصال الإنترنت وحاول مرة أخرى.',
      );
    } catch (_) {
      throw const ServerException(
        'حدث خطأ أثناء تحليل الصورة. يرجى المحاولة مرة أخرى.',
      );
    }
  }

  Future<String?> _generateViaFirebaseAi(Uint8List compressedJpegBytes) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: _config.geminiModel,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: _buildResponseSchema(),
      ),
    );

    final response = await model.generateContent([
      Content.multi([
        const TextPart(_nutritionPrompt),
        InlineDataPart('image/jpeg', compressedJpegBytes),
      ]),
    ]).timeout(const Duration(seconds: 30));

    return response.text;
  }
}
