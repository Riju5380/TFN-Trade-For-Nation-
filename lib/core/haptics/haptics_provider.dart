/// Riverpod provider for the app's haptic feedback preference.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../storage/haptics_storage.dart';

/// Manages the app's [HapticsMode], persisting the user's explicit choice
/// (from the Profile screen's System/On/Off selector) via [HapticsStorage].
///
/// Starts on [HapticsMode.system] until the persisted value (if any) loads,
/// same "assume the friendlier default first" pattern as `ThemeModeNotifier`.
class HapticsNotifier extends StateNotifier<HapticsMode> {
  final HapticsStorage _storage;

  /// Constructs a [HapticsNotifier] and loads any previously-saved choice.
  HapticsNotifier(this._storage) : super(HapticsMode.system) {
    _restore();
  }

  Future<void> _restore() async {
    final saved = await _storage.readMode();
    if (saved != null) state = saved;
  }

  /// Switches to [mode] and persists the choice.
  Future<void> setMode(HapticsMode mode) async {
    state = mode;
    await _storage.saveMode(mode);
  }
}

/// Provider exposing the app's current [HapticsMode] and the notifier that
/// changes it.
final hapticsModeProvider = StateNotifierProvider<HapticsNotifier, HapticsMode>(
  (ref) => HapticsNotifier(ref.watch(hapticsStorageProvider)),
);

/// Whether a tab switch should actually call `HapticFeedback.selectionClick()`
/// (see `bottom_nav_bar.dart`) — `true` for both [HapticsMode.system] and
/// [HapticsMode.on].
///
/// [HapticsMode.system] and [HapticsMode.on] are deliberately
/// indistinguishable here: the platform call itself already silently
/// respects the phone's own system-level haptics/vibration setting (iOS's
/// "System Haptics" toggle, Android's "Touch feedback" setting) — there is
/// no cross-platform Flutter API to separately *read* that system setting
/// and decide not to call at all, the way `ThemeMode.system` can read
/// `MediaQuery.platformBrightnessOf` and act on it directly. So "System"
/// and "On" both mean "make the call, let the OS decide" in code; only
/// [HapticsMode.off] actually changes behavior, by skipping the call
/// entirely regardless of the system setting.
final hapticsEnabledProvider = Provider<bool>((ref) {
  return ref.watch(hapticsModeProvider) != HapticsMode.off;
});
