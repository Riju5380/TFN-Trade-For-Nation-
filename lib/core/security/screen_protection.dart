/// Blocks screenshots and screen recording on paid lesson screens.
library;

import 'package:flutter/services.dart';

/// Turns Android's "secure window" flag on and off.
///
/// While secure, screenshots and screen recordings of the app show a black
/// screen, which protects paid course videos and documents. The native side
/// lives in `MainActivity.kt`. On platforms without that channel (iOS, tests,
/// desktop) every call quietly does nothing, so callers never need to care.
class ScreenProtection {
  ScreenProtection._();

  static const MethodChannel _channel = MethodChannel('tfn/screen_protection');

  /// Turns the secure flag on ([secure] `true`) or off. Never throws.
  static Future<void> setSecure(bool secure) async {
    try {
      await _channel.invokeMethod<void>('setSecure', {'secure': secure});
    } catch (_) {
      // No native handler on this platform — nothing to protect there.
    }
  }
}
