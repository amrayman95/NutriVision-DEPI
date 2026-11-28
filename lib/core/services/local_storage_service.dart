import 'package:hive_flutter/hive_flutter.dart';

/// Abstraction over local key-value storage so production uses Hive
/// and unit/widget tests can use [InMemoryLocalStorageService].
abstract interface class LocalStorageService {
  String? getString(String key);

  Future<void> setString(String key, String value);

  Future<void> remove(String key);
}

class HiveLocalStorageService implements LocalStorageService {
  HiveLocalStorageService(this._box);

  static const String defaultBoxName = 'nutrivision_box';

  final Box<String> _box;

  static Future<HiveLocalStorageService> init() async {
    await Hive.initFlutter();
    final box = await Hive.openBox<String>(defaultBoxName);
    return HiveLocalStorageService(box);
  }

  @override
  String? getString(String key) => _box.get(key);

  @override
  Future<void> setString(String key, String value) => _box.put(key, value);

  @override
  Future<void> remove(String key) => _box.delete(key);
}

class InMemoryLocalStorageService implements LocalStorageService {
  final Map<String, String> _store = {};

  @override
  String? getString(String key) => _store[key];

  @override
  Future<void> setString(String key, String value) async {
    _store[key] = value;
  }

  @override
  Future<void> remove(String key) async {
    _store.remove(key);
  }
}
