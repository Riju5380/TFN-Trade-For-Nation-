/// MSG91 `sendotp_flutter_sdk` widget credentials.
///
/// See `mobile.txt` (the provider's SDK doc) for how these two values are
/// generated on MSG91's dashboard.
library;

/// Central place for the OTP provider's widget credentials.
///
/// Both values come from `--dart-define-from-file` (never hardcode them —
/// [authToken] is a real secret). Run with:
/// `flutter run --dart-define-from-file=otp_secrets.json`
/// using a local, gitignored `otp_secrets.json` shaped like
/// `otp_secrets.example.json`.
class OtpProviderConfig {
  OtpProviderConfig._();

  /// The MSG91 widget ID. Empty if unconfigured, which makes
  /// [OtpProviderConfig.isConfigured] false so a missing secrets file fails
  /// loudly at OTP-send time instead of silently hitting MSG91 with blank
  /// credentials.
  static const String widgetId = String.fromEnvironment('MSG91_WIDGET_ID');

  /// The MSG91 auth token paired with [widgetId].
  static const String authToken = String.fromEnvironment('MSG91_AUTH_TOKEN');

  /// Whether both credentials were actually supplied at build time.
  static bool get isConfigured => widgetId.isNotEmpty && authToken.isNotEmpty;
}
