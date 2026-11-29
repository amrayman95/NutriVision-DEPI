import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../services/local_storage_service.dart';

/// Persists and broadcasts the user's preferred [ThemeMode]:
/// [ThemeMode.system], [ThemeMode.light], or [ThemeMode.dark].
class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit(LocalStorageService storage)
      : _storage = storage,
        super(_decode(_storageKeyRead(storage)));

  final LocalStorageService _storage;

  static const String _storageKey = 'app_theme_mode_v1';

  static String? _storageKeyRead(LocalStorageService storage) =>
      storage.getString(_storageKey);

  static ThemeMode _decode(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _encode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    emit(mode);
    await _storage.setString(_storageKey, _encode(mode));
  }
}
