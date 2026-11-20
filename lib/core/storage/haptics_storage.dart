/// On-device storage for the user's haptic feedback preference.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// The user's haptic feedback choice, picked on the Profile screen — same
/// 3-way shape as [ThemeMode] (System/Light/Dark).
enum HapticsMode {
  /// Follow the phone's own system-level haptics/vibration setting.
  ///
  /// This behaves identically to [on] in code — see
  /// `core/haptics/haptics_provider.dart`'s doc comment for why — but is
  /// kept as its own explicit choice (and the default) so the Profile
  /// screen reads the same as the System/Light/Dark theme selector, rather
  /// than silently collapsing to a 2-way switch.
  system,

  /// Always play the haptic tick.
  on,

  /// Never play the haptic tick, regardless of the system setting.
  off,
}

/// Persists the user's On/Off/System haptics choice, so it survives an app
/// restart.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [hapticsStorageProvider] with an in-memory fake instead of touching the
/// real secure-storage platform channel — mirrors `theme_storage.dart`.
abstract class HapticsStorage {
  /// Saves the chosen [mode].
  Future<void> saveMode(HapticsMode mode);

  /// Reads the persisted mode, or `null` if nothing was ever saved (treated
  /// the same as [HapticsMode.system] by `HapticsNotifier`).
  Future<HapticsMode?> readMode();
}

/// Real [HapticsStorage] backed by [FlutterSecureStorage].
class SecureHapticsStorage implements HapticsStorage {
  static const _hapticsModeKey = 'haptics_mode';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureHapticsStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureHapticsStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveMode(HapticsMode mode) =>
      _storage.write(key: _hapticsModeKey, value: mode.name);

  @override
  Future<HapticsMode?> readMode() async {
    final value = await _storage.read(key: _hapticsModeKey);
    return switch (value) {
      'system' => HapticsMode.system,
      'on' => HapticsMode.on,
      'off' => HapticsMode.off,
      _ => null,
    };
  }
}

/// Provider exposing the [HapticsStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final hapticsStorageProvider =
    Provider<HapticsStorage>((ref) => SecureHapticsStorage());
