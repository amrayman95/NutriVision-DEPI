import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nutrivision/core/errors/exceptions.dart';
import 'package:nutrivision/core/errors/failures.dart';
import 'package:nutrivision/features/ai_scanner/data/datasources/firebase_ai_vision_remote_datasource.dart';
import 'package:nutrivision/features/ai_scanner/data/models/gemini_meal_response_model.dart';
import 'package:nutrivision/features/ai_scanner/data/models/open_food_facts_product_model.dart';
import 'package:nutrivision/features/ai_scanner/domain/entities/analyzed_meal_entity.dart';
import 'package:nutrivision/features/ai_scanner/domain/entities/meal_ingredient_entity.dart';
import 'package:nutrivision/features/ai_scanner/domain/entities/scanner_mode.dart';
import 'package:nutrivision/features/ai_scanner/domain/usecases/analyze_meal_image_usecase.dart';
import 'package:nutrivision/features/ai_scanner/domain/usecases/scan_barcode_usecase.dart';
import 'package:nutrivision/features/ai_scanner/presentation/cubit/ai_scanner_cubit.dart';
import 'package:nutrivision/features/ai_scanner/presentation/cubit/ai_scanner_state.dart';

class _MockAnalyzeMealImageUseCase extends Mock
    implements AnalyzeMealImageUseCase {}

class _MockScanBarcodeUseCase extends Mock implements ScanBarcodeUseCase {}

void main() {
  late _MockAnalyzeMealImageUseCase mockAnalyze;
  late _MockScanBarcodeUseCase mockBarcode;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    mockAnalyze = _MockAnalyzeMealImageUseCase();
    mockBarcode = _MockScanBarcodeUseCase();
  });

  group('Module 2 AI Scanner & Barcode', () {
    test('parses Gemini JSON and rejects non-food images', () {
      const validJson = '''
      {
        "is_food": true,
        "meal_name_ar": "دجاج وأرز",
        "ingredients": [
          {
            "name_ar": "أرز أبيض",
            "estimated_grams": 150,
            "calories_per_100g": 130,
            "protein_per_100g": 2.7,
            "carbs_per_100g": 28,
            "fats_per_100g": 0.3
          }
        ]
      }
      ''';
      final meal = GeminiMealResponseModel.fromRawText(validJson).toEntity();
      expect(meal.totalCalories, closeTo(195, 0.1));

      const invalidJson = '{"is_food": false, "meal_name_ar": "", "ingredients": []}';
      expect(
        () => GeminiMealResponseModel.fromRawText(invalidJson).toEntity(),
        throwsA(isA<UnclearImageException>()),
      );
    });

    test('parses OpenFoodFacts v2 product and throws on status != 1', () {
      final model = OpenFoodFactsProductModel.fromJson(
        {
          'status': 1,
          'product': {
            'product_name_ar': 'شوفان عضوي',
            'serving_quantity': 50,
            'nutriments': {
              'energy-kcal_100g': 380,
              'proteins_100g': 14,
              'carbohydrates_100g': 64,
              'fat_100g': 7,
            },
          },
        },
        barcode: '6221112223334',
      );
      expect(model.toEntity().totalCalories, closeTo(190, 0.1));

      expect(
        () => OpenFoodFactsProductModel.fromJson({'status': 0}, barcode: '000'),
        throwsA(isA<ProductNotFoundException>()),
      );
    });

    blocTest<AiScannerCubit, AiScannerState>(
      'emits Capturing -> AnalyzingImage -> SuccessWithIngredients and scales weight',
      build: () {
        when(() => mockAnalyze(any())).thenAnswer(
          (_) async => const Success(
            AnalyzedMealEntity(
              mealNameAr: 'دجاج مشوي',
              source: MealAnalysisSource.aiVision,
              ingredients: [
                MealIngredientEntity(
                  id: 'ch1',
                  nameAr: 'صدور دجاج',
                  weightGrams: 100,
                  caloriesPer100g: 165,
                  proteinPer100g: 31,
                  carbsPer100g: 0,
                  fatsPer100g: 3.6,
                ),
              ],
            ),
          ),
        );
        return AiScannerCubit(
          analyzeMealImageUseCase: mockAnalyze,
          scanBarcodeUseCase: mockBarcode,
        );
      },
      act: (cubit) async {
        cubit.startCapturing();
        await cubit.analyzeMealBytes(Uint8List.fromList([1, 2, 3]));
        cubit.updateIngredientWeight('ch1', 200);
      },
      expect: () => [
        const AiScannerCapturing(mode: ScannerMode.aiMealVision),
        isA<AiScannerAnalyzingImage>(),
        isA<AiScannerSuccessWithIngredients>()
            .having((s) => s.meal.totalCalories, 'cals', 165),
        isA<AiScannerSuccessWithIngredients>()
            .having((s) => s.meal.totalCalories, 'scaled cals', 330),
      ],
    );

    test(
        'FirebaseAiVisionRemoteDataSource parses real AI JSON without user API key',
        () async {
      final dataSource = FirebaseAiVisionRemoteDataSource(
        generateJsonOverride: (_) async => '''
{
  "is_food": true,
  "meal_name_ar": "كشري مصري",
  "ingredients": [
    {
      "name_ar": "أرز وعدس",
      "estimated_grams": 250,
      "calories_per_100g": 150,
      "protein_per_100g": 5.5,
      "carbs_per_100g": 28.0,
      "fats_per_100g": 1.8
    }
  ]
}
''',
      );

      final result = await dataSource.analyzeMealImage(Uint8List.fromList([1, 2, 3]));
      expect(result.isDemo, isFalse);
      expect(result.model.mealNameAr, 'كشري مصري');
      expect(result.model.ingredients.length, 1);
      expect(result.model.ingredients.first.estimatedGrams, 250);
    });
  });
}
