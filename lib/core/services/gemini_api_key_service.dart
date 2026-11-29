import '../../../../core/config/app_config.dart';
import '../../../../core/services/local_storage_service.dart';

/// Stores and resolves the user's Gemini API key locally on-device (Hive)
/// with fallback to compile-time `--dart-define=GEMINI_API_KEY=...`.
class GeminiApiKeyService {
  GeminiApiKeyService(
    LocalStorageService storage, {
    AppConfig config = const AppConfig(),
  }) : this._(storage, config: config);

  GeminiApiKeyService._(
    this._storage, {
    required this._config,
  });

  final LocalStorageService _storage;
  final AppConfig _config;

  static const String _storageKey = 'gemini_api_key_v1';

  String get apiKey {
    final saved = _storage.getString(_storageKey)?.trim() ?? '';
    if (saved.isNotEmpty) return saved;
    return _config.geminiApiKey.trim();
  }

  bool get hasApiKey => apiKey.isNotEmpty;

  bool get isStoredLocally =>
      (_storage.getString(_storageKey)?.trim() ?? '').isNotEmpty;

  Future<void> saveApiKey(String key) async {
    final trimmed = key.trim();
    if (trimmed.isEmpty) {
      await clearApiKey();
      return;
    }
    await _storage.setString(_storageKey, trimmed);
  }

  Future<void> clearApiKey() => _storage.remove(_storageKey);
}
