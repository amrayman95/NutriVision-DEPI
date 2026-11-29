import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:firebase_ai/firebase_ai.dart' hide ServerException;

import '../../../../core/config/app_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../../../../core/services/ai_usage_quota_service.dart';
import '../../domain/entities/food_item_entity.dart';

abstract interface class GlobalFoodRemoteDataSource {
  Future<List<FoodItemEntity>> searchOpenFoodFacts(String query);

  Future<List<FoodItemEntity>> searchWithAi(String query);
}

class NoOpGlobalFoodRemoteDataSource implements GlobalFoodRemoteDataSource {
  const NoOpGlobalFoodRemoteDataSource();

  @override
  Future<List<FoodItemEntity>> searchOpenFoodFacts(String query) async =>
      const [];

  @override
  Future<List<FoodItemEntity>> searchWithAi(String query) async => const [];
}

/// Global online & AI food search engine:
/// 1. Searches OpenFoodFacts global food database by keyword.
/// 2. Falls back on tap to Gemini 3.8 Flash (Firebase AI Logic) to look up
///    accurate nutrition values for ANY food, dish, or brand worldwide.
class GlobalFoodRemoteDataSourceImpl implements GlobalFoodRemoteDataSource {
  const GlobalFoodRemoteDataSourceImpl({
    required Dio dio,
    AppConfig config = const AppConfig(),
    bool enableFirebaseAi = true,
    AiUsageQuotaService? quotaService,
    Future<String?> Function(String query)? generateJsonOverride,
  }) : this._(
          dio: dio,
          config: config,
          enableFirebaseAi: enableFirebaseAi,
          quotaService: quotaService,
          generateJsonOverride: generateJsonOverride,
        );

  const GlobalFoodRemoteDataSourceImpl._({
    required this._dio,
    required this._config,
    required this._enableFirebaseAi,
    required this._quotaService,
    required this._generateJsonOverride,
  });

  final Dio _dio;
  final AppConfig _config;
  final bool _enableFirebaseAi;
  final AiUsageQuotaService? _quotaService;
  final Future<String?> Function(String query)? _generateJsonOverride;

  @override
  Future<List<FoodItemEntity>> searchOpenFoodFacts(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final response = await _dio
          .get<Map<String, dynamic>>(
            '${_config.openFoodFactsBaseUrl}/cgi/search.pl',
            queryParameters: {
              'search_terms': trimmed,
              'search_simple': 1,
              'action': 'process',
              'json': 1,
              'page_size': 12,
              'fields':
                  'code,product_name,product_name_ar,brands,nutriments,serving_quantity',
            },
            options: Options(
              receiveTimeout: const Duration(seconds: 8),
              sendTimeout: const Duration(seconds: 5),
            ),
          )
          .timeout(const Duration(seconds: 9));

      final productsRaw = response.data?['products'];
      if (productsRaw is! List) return const [];

      final parsed = <FoodItemEntity>[];
      for (final raw in productsRaw) {
        if (raw is! Map) continue;
        final item = _parseOpenFoodFactsProduct(Map<String, dynamic>.from(raw));
        if (item != null) parsed.add(item);
      }
      return parsed;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<FoodItemEntity>> searchWithAi(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    if (!_enableFirebaseAi && _generateJsonOverride == null) {
      throw const ServerException(
        'البحث الذكي بالـ AI غير متصل حالياً بمشروع Firebase.',
      );
    }

    try {
      _quotaService?.ensureQuotaAvailable();

      final rawText = _generateJsonOverride != null
          ? await _generateJsonOverride(trimmed)
          : await _queryGeminiForFoods(trimmed);

      if (rawText == null || rawText.trim().isEmpty) {
        throw const ServerException('لم يرجع البحث الذكي نتائج لهذه الأكلة.');
      }

      final parsed = _parseAiFoodList(rawText);
      await _quotaService?.consumeOne();
      return parsed;
    } on AppException {
      rethrow;
    } on FirebaseAIException catch (e) {
      if (e.message.toLowerCase().contains('app check')) {
        throw const ServerException(
          'تحقق App Check مفعّل على Firebase AI Logic. اجعله Unenforced في Firebase Console ثم أعد المحاولة.',
        );
      }
      throw ServerException('تعذر البحث بالذكاء الاصطناعي: ${e.message}');
    } catch (_) {
      throw const ServerException(
        'تعذر جلب بيانات الأكلة من الذكاء الاصطناعي حالياً.',
      );
    }
  }

  Future<String?> _queryGeminiForFoods(String query) async {
    final model = FirebaseAI.googleAI().generativeModel(
      model: _config.geminiModel,
      generationConfig: GenerationConfig(
        responseMimeType: 'application/json',
        responseSchema: Schema.object(
          properties: {
            'foods': Schema.array(
              items: Schema.object(
                properties: {
                  'name_ar': Schema.string(),
                  'name_en': Schema.string(),
                  'calories_per_100g': Schema.number(),
                  'protein_per_100g': Schema.number(),
                  'carbs_per_100g': Schema.number(),
                  'fats_per_100g': Schema.number(),
                  'fiber_per_100g': Schema.number(nullable: true),
                  'serving_label_ar': Schema.string(nullable: true),
                  'serving_grams': Schema.number(nullable: true),
                },
                optionalProperties: const [
                  'fiber_per_100g',
                  'serving_label_ar',
                  'serving_grams',
                ],
              ),
            ),
          },
        ),
      ),
    );

    final prompt = '''
أنت خبير تغذية عالمي. يبحث المستخدم عن: "$query".
أرجع من 1 إلى 3 خيارات دقيقة ومناسبة (بالعربية الواضحة مع الاسم الإنجليزي) تتطابق مع طلب المستخدم من أي مطبخ عالمي أو عربي أو منتج غذائي، مع القيم الغذائية الواقعية لكل 100 جرام والحصة الشائعة (مثل: طبق 250 جم، قطعة 100 جم، كوب 240 جم).
''';

    final response = await model
        .generateContent([Content.text(prompt)]).timeout(
            const Duration(seconds: 25));
    return response.text;
  }

  List<FoodItemEntity> _parseAiFoodList(String rawJson) {
    final cleaned = rawJson
        .replaceAll('```json', '')
        .replaceAll('```', '')
        .trim();
    final decoded = jsonDecode(cleaned);
    final foodsRaw = decoded is Map ? decoded['foods'] : null;
    if (foodsRaw is! List) return const [];

    final results = <FoodItemEntity>[];
    for (var i = 0; i < foodsRaw.length; i++) {
      final raw = foodsRaw[i];
      if (raw is! Map) continue;
      final map = Map<String, dynamic>.from(raw);
      final nameAr = (map['name_ar'] as String?)?.trim() ?? '';
      if (nameAr.isEmpty) continue;
      final nameEn = (map['name_en'] as String?)?.trim();
      final kcal = _toDouble(map['calories_per_100g']).clamp(0.0, 950.0);
      final protein = _toDouble(map['protein_per_100g']).clamp(0.0, 100.0);
      final carbs = _toDouble(map['carbs_per_100g']).clamp(0.0, 100.0);
      final fats = _toDouble(map['fats_per_100g']).clamp(0.0, 100.0);
      final fiber = _toDouble(map['fiber_per_100g']).clamp(0.0, 50.0);
      final servingGrams = _toDouble(map['serving_grams']).clamp(0.0, 1500.0);
      final servingLabel = (map['serving_label_ar'] as String?)?.trim();

      final units = <PortionUnit>[
        if (servingLabel != null &&
            servingLabel.isNotEmpty &&
            servingGrams >= 5)
          PortionUnit(
            labelAr: '$servingLabel (${servingGrams.round()} جم)',
            gramsPerUnit: servingGrams,
          ),
        const PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
      ];

      results.add(
        FoodItemEntity(
          id: 'ai_food_${nameAr.hashCode}_$i',
          nameAr: nameAr,
          nameEn: nameEn,
          category: FoodCategory.fastFood,
          caloriesPer100g: kcal,
          proteinPer100g: protein,
          carbsPer100g: carbs,
          fatsPer100g: fats,
          fiberPer100g: fiber,
          availableUnits: units,
          ingredientsSummary:
              'AI • ${kcal.round()} سعرة / 100 جم • بروتين ${protein.toStringAsFixed(1)}جم',
        ),
      );
    }
    return results;
  }

  FoodItemEntity? _parseOpenFoodFactsProduct(Map<String, dynamic> map) {
    final code = (map['code']?.toString() ?? '').trim();
    final nameAr = (map['product_name_ar'] as String?)?.trim() ?? '';
    final nameEn = (map['product_name'] as String?)?.trim() ?? '';
    final displayName = nameAr.isNotEmpty ? nameAr : nameEn;
    if (displayName.isEmpty || code.isEmpty) return null;

    final nutrimentsRaw = map['nutriments'];
    if (nutrimentsRaw is! Map) return null;
    final n = Map<String, dynamic>.from(nutrimentsRaw);

    var kcal = _toDouble(n['energy-kcal_100g']);
    if (kcal <= 0) {
      final kj = _toDouble(n['energy-kj_100g']);
      if (kj > 0) kcal = kj / 4.184;
    }
    final protein = _toDouble(n['proteins_100g']).clamp(0.0, 100.0);
    final carbs = _toDouble(n['carbohydrates_100g']).clamp(0.0, 100.0);
    final fats = _toDouble(n['fat_100g']).clamp(0.0, 100.0);
    final fiber = _toDouble(n['fiber_100g']).clamp(0.0, 50.0);
    if (kcal <= 0 && protein == 0 && carbs == 0 && fats == 0) return null;

    final servingGrams = _toDouble(map['serving_quantity']);
    final brand = (map['brands'] as String?)?.split(',').first.trim();

    return FoodItemEntity(
      id: 'off_$code',
      nameAr: displayName,
      nameEn: brand != null && brand.isNotEmpty ? brand : (nameEn.isEmpty ? null : nameEn),
      category: FoodCategory.fastFood,
      caloriesPer100g: kcal.clamp(0.0, 950.0),
      proteinPer100g: protein,
      carbsPer100g: carbs,
      fatsPer100g: fats,
      fiberPer100g: fiber,
      availableUnits: [
        if (servingGrams >= 5 && servingGrams <= 1000)
          PortionUnit(
            labelAr: 'حصة (${servingGrams.round()} جم)',
            gramsPerUnit: servingGrams,
          ),
        const PortionUnit(labelAr: 'بالجرام', gramsPerUnit: 1),
      ],
    );
  }

  static double _toDouble(Object? val) {
    if (val is num) return val.toDouble();
    if (val is String) return double.tryParse(val) ?? 0.0;
    return 0.0;
  }
}
