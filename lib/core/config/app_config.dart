/// Runtime configuration for external APIs & image processing.
class AppConfig {
  const AppConfig({
    this.geminiApiKey = const String.fromEnvironment('GEMINI_API_KEY'),
    this.geminiModel = 'gemini-3.8-flash',
    this.geminiInteractionsUrl =
        'https://generativelanguage.googleapis.com/v1beta/interactions',
    this.geminiApiRevision = '2026-05-20',
    this.openFoodFactsBaseUrl = 'https://world.openfoodfacts.org',
    this.maxImageDimension = 1024,
    this.jpegQuality = 75,
    this.allowDemoFallback = false,
  });

  final String geminiApiKey;
  final String geminiModel;
  final String geminiInteractionsUrl;
  final String geminiApiRevision;
  final String openFoodFactsBaseUrl;
  final int maxImageDimension;
  final int jpegQuality;
  final bool allowDemoFallback;

  bool get hasGeminiApiKey => geminiApiKey.trim().isNotEmpty;
}
