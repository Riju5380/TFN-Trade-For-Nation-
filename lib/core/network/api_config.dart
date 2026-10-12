/// Backend API base URL configuration.
///
/// See `docs/FLUTTER_APP_API_GUIDE.md` §2 for the full contract this app talks to.
library;

/// Central place for the backend API's base URL.
class ApiConfig {
  ApiConfig._();

  /// The base URL every API call is relative to (e.g. `$baseUrl/login`).
  ///
  /// Defaults to production. Point this at the backend dev's own machine
  /// while testing locally with:
  /// `flutter run --dart-define=API_BASE_URL=http://<their-ip>:8000/api/v1`
  static const String baseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://tradefornation.tech/api/v1',
  );
}
