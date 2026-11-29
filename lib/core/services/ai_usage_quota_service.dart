import 'dart:convert';

import '../errors/exceptions.dart';
import 'local_storage_service.dart';

/// Persists and enforces a per-device daily AI request quota so shared
/// Firebase AI Logic / Gemini resources stay fast and available for all users.
class AiUsageQuotaService {
  const AiUsageQuotaService(
    LocalStorageService storage, {
    int maxDailyRequests = 15,
    DateTime Function()? nowProvider,
  }) : this._(
          storage,
          maxDailyRequests: maxDailyRequests,
          nowProvider: nowProvider,
        );

  const AiUsageQuotaService._(
    this._storage, {
    required this.maxDailyRequests,
    required this._nowProvider,
  });

  final LocalStorageService _storage;
  final int maxDailyRequests;
  final DateTime Function()? _nowProvider;

  static const String _storageKey = 'ai_daily_usage_v1';

  String _todayKey() {
    final now = _nowProvider?.call() ?? DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Number of successful AI requests recorded on the current calendar day.
  int get usedToday {
    final raw = _storage.getString(_storageKey);
    if (raw == null || raw.isEmpty) return 0;
    try {
      final map = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      if (map['date'] != _todayKey()) return 0;
      return (map['count'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Remaining AI requests available today.
  int get remainingToday =>
      (maxDailyRequests - usedToday).clamp(0, maxDailyRequests);

  /// Whether the user can execute at least one more AI request today.
  bool get hasQuotaRemaining => remainingToday > 0;

  /// Throws [ServerException] if the user has exhausted today's AI allowance.
  void ensureQuotaAvailable() {
    if (!hasQuotaRemaining) {
      throw ServerException(
        'وصلت للحد اليومي للذكاء الاصطناعي ($maxDailyRequests عمليات/يوم). يمكنك متابعة البحث في أكثر من 3000 صنف أوفلاين أو المحاولة غداً.',
      );
    }
  }

  /// Records one completed AI request against today's counter.
  Future<void> consumeOne() async {
    final payload = jsonEncode({
      'date': _todayKey(),
      'count': usedToday + 1,
    });
    await _storage.setString(_storageKey, payload);
  }
}
