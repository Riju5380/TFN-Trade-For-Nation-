/// Connection settings for the Reverb WebSocket server used by Live Calls'
/// realtime delivery — see `BACKEND_API_STATUS.md` §11.
library;

import '../network/api_config.dart';

/// Central place for Reverb/Pusher-protocol connection settings.
///
/// Defaults match PRODUCTION (docs/backend/BACKEND_API_STATUS.md §1), just like
/// [ApiConfig.baseUrl] defaults to the production API — a build that talked to
/// the production API but a localhost socket would silently get no realtime at
/// all. To point at a local backend instead, override them, for example:
/// `flutter run --dart-define=REVERB_HOST=<ip> --dart-define=REVERB_WS_PORT=8080 --dart-define=REVERB_ENCRYPTED=false`
class ReverbConfig {
  ReverbConfig._();

  /// The Reverb app key — public, safe to embed. Never the app *secret*,
  /// which is server-side-only and has no role in the app's connection.
  static const String key = String.fromEnvironment(
    'REVERB_APP_KEY',
    defaultValue: '3d0ea153c3cd2c5091bf',
  );

  /// The Reverb server's host (no scheme/port).
  static const String host = String.fromEnvironment(
    'REVERB_HOST',
    defaultValue: 'tradefornation.tech',
  );

  /// The unencrypted WebSocket port, used when [encrypted] is false.
  static const int wsPort = int.fromEnvironment(
    'REVERB_WS_PORT',
    defaultValue: 8080,
  );

  /// The encrypted WebSocket port, used when [encrypted] is true (nginx proxies
  /// `/app/` on 443 to Reverb in production).
  static const int wssPort = int.fromEnvironment(
    'REVERB_WSS_PORT',
    defaultValue: 443,
  );

  /// Whether to connect over `wss://` (production) instead of `ws://` (the
  /// local dev default). On by default because production serves `wss://`.
  static const bool encrypted = bool.fromEnvironment(
    'REVERB_ENCRYPTED',
    defaultValue: true,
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
