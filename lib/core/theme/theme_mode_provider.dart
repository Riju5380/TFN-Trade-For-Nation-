/// Riverpod provider for the app's current light/dark mode.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/theme_storage.dart';

/// Manages the app's [ThemeMode], persisting the user's explicit choice
/// (from the Profile screen's toggle) via [ThemeStorage].
///
/// Starts on [ThemeMode.system] until the persisted value (if any) loads,
/// so the app follows the device's setting until the user picks one
/// explicitly.
class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  final ThemeStorage _storage;

  /// Constructs a [ThemeModeNotifier] and loads any previously-saved choice.
  ThemeModeNotifier(this._storage) : super(ThemeMode.system) {
    _restore();
  }

  Future<void> _restore() async {
    final saved = await _storage.readThemeMode();
    if (saved != null) state = saved;
  }

  /// Switches to [mode] (light, dark, or system-default) and persists the
  /// choice.
  Future<void> setThemeMode(ThemeMode mode) async {
    state = mode;
    await _storage.saveThemeMode(mode);
  }
}

/// Provider exposing the app's current [ThemeMode] and the notifier that
/// changes it.
final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  return ThemeModeNotifier(ref.watch(themeStorageProvider));
});
