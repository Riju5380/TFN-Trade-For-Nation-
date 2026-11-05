/// Blocks screenshots and screen recording while paid content is on screen.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Turns Android's `FLAG_SECURE` on and off for the app window.
///
/// While on, screenshots are blocked and screen recordings show a black
/// screen — used on the video player and document viewer so paid course
/// material is harder to copy. Handled natively in `MainActivity.kt` on the
/// `tfn/secure_screen` channel.
///
/// Only active in RELEASE builds, so that during development (debug builds)
/// screenshots and screen recording still work. iOS has no equivalent
/// switch, so there it does nothing; the on-screen watermark is the
/// deterrent instead.
class SecureScreen {
  SecureScreen._();

  static const MethodChannel _channel = MethodChannel('tfn/secure_screen');

  /// Blocks screenshots/recording until [disable] is called.
  static Future<void> enable() => _set(true);

  /// Allows screenshots/recording again.
  static Future<void> disable() => _set(false);

  static Future<void> _set(bool enabled) async {
    if (!kReleaseMode) return;
    try {
      await _channel.invokeMethod<void>('setSecure', {'enabled': enabled});
    } on MissingPluginException {
      // Platform without the native handler (iOS, tests): nothing to do.
    } on PlatformException {
      // Best effort only.
    }
  }
}
