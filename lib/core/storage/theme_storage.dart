/// On-device storage for the user's chosen theme mode.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the user's light/dark/system mode choice so it survives an app
/// restart.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [themeStorageProvider] with an in-memory fake instead of touching the
/// real secure-storage platform channel — mirrors `session_storage.dart`.
abstract class ThemeStorage {
  /// Saves the chosen [mode] ('light', 'dark', or 'system').
  Future<void> saveThemeMode(ThemeMode mode);

  /// Reads the persisted mode, or `null` if nothing was ever saved (treated
  /// the same as [ThemeMode.system] by [ThemeModeNotifier]).
  Future<ThemeMode?> readThemeMode();
}

/// Real [ThemeStorage] backed by [FlutterSecureStorage].
class SecureThemeStorage implements ThemeStorage {
  static const _themeModeKey = 'theme_mode';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureThemeStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureThemeStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveThemeMode(ThemeMode mode) =>
      _storage.write(key: _themeModeKey, value: mode.name);

  @override
  Future<ThemeMode?> readThemeMode() async {
    final value = await _storage.read(key: _themeModeKey);
    return switch (value) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      'system' => ThemeMode.system,
      _ => null,
    };
  }
}

/// Provider exposing the [ThemeStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final themeStorageProvider =
    Provider<ThemeStorage>((ref) => SecureThemeStorage());
