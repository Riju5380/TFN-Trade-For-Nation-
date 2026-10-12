/// Connection settings for the Reverb WebSocket server used by Live Calls'
/// realtime delivery — see `docs/LIVE_CALLS_GUIDE.md` §6.2.
library;

import '../network/api_config.dart';

/// Central place for Reverb/Pusher-protocol connection settings.
///
/// Defaults match the guide's documented **local dev** values. Per the
/// guide's own warning, these are not safe to ship in a release build — ask
/// the backend team for the real production values and pass them via
/// `--dart-define`, the same override pattern [ApiConfig.baseUrl] uses:
/// `flutter run --dart-define=REVERB_HOST=<host> --dart-define=REVERB_ENCRYPTED=true`
class ReverbConfig {
  ReverbConfig._();

  /// The Reverb app key — public, safe to embed. Never the app *secret*,
  /// which is server-side-only and has no role in the app's connection.
  static const String key = String.fromEnvironment(
    'REVERB_APP_KEY',
    defaultValue: '6rlxnap1ecklik2hsxig',
  );

  /// The Reverb server's host (no scheme/port).
  static const String host = String.fromEnvironment(
    'REVERB_HOST',
    defaultValue: 'localhost',
  );

  /// The unencrypted WebSocket port, used when [encrypted] is false.
  static const int wsPort = int.fromEnvironment(
    'REVERB_WS_PORT',
    defaultValue: 8080,
  );

  /// The encrypted WebSocket port, used when [encrypted] is true.
  static const int wssPort = int.fromEnvironment(
    'REVERB_WSS_PORT',
    defaultValue: 443,
  );

  /// Whether to connect over `wss://` (production) instead of `ws://` (the
  /// guide's local dev default).
  static const bool encrypted = bool.fromEnvironment(
    'REVERB_ENCRYPTED',
    defaultValue: false,
  );

  /// Where private-channel subscriptions are authenticated
  /// (`POST /broadcasting/auth`, §6.3) — the same host as [ApiConfig.baseUrl]
  /// with its `/api/v1` suffix swapped out, since this route sits outside
  /// the API's versioned prefix.
  static String get authEndpoint {
    const apiSuffix = '/api/v1';
    final base = ApiConfig.baseUrl.endsWith(apiSuffix)
        ? ApiConfig.baseUrl
            .substring(0, ApiConfig.baseUrl.length - apiSuffix.length)
        : ApiConfig.baseUrl;
    return '$base/broadcasting/auth';
  }
}
