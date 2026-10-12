/// Exception type for backend API errors.
///
/// See `docs/FLUTTER_APP_API_GUIDE.md` §6 — every error response is JSON in one of
/// a handful of shapes (422 validation, 401 unauthenticated, 429 rate-limited,
/// 404/500 generic). This class normalizes all of them into one type so
/// screens only need to branch on [statusCode] and [fieldErrors].
library;

/// Thrown by [ApiClient] whenever the backend responds with a non-2xx status.
class ApiException implements Exception {
  /// The HTTP status code returned (422, 401, 429, 404, 500, ...).
  final int statusCode;

  /// The top-level `message` field. On a 422 this is always the generic
  /// "The given data was invalid." — read [fieldErrors] instead for the
  /// actually useful text.
  final String message;

  /// Field-level validation messages from a 422 response's `errors` map
  /// (field name → list of messages), or empty for non-422 errors.
  final Map<String, List<String>> fieldErrors;

  /// Seconds to wait before retrying, from a 429 response's `Retry-After`
  /// header — `null` for any other status, or if a 429 somehow lacks it.
  final int? retryAfterSeconds;

  /// The full decoded JSON error body, verbatim. [message]/[fieldErrors]/
  /// [retryAfterSeconds] above cover the shapes shared across this whole
  /// API (§6) — this is an escape hatch for the handful of endpoints that
  /// return an extra, endpoint-specific top-level field (e.g. Community
  /// Chat's `required` on its access-rule `403`, §5.28/§5.29), so a
  /// repository can read its own field without [ApiClient]/[ApiException]
  /// needing to know about it.
  final Map<String, dynamic> body;

  /// Constructs an [ApiException].
  const ApiException({
    required this.statusCode,
    required this.message,
    this.fieldErrors = const {},
    this.retryAfterSeconds,
    this.body = const {},
  });

  /// The first validation message for [field], or `null` if there isn't one.
  String? firstErrorFor(String field) {
    final messages = fieldErrors[field];
    return messages == null || messages.isEmpty ? null : messages.first;
  }

  @override
  String toString() => 'ApiException($statusCode, $message)';
}
