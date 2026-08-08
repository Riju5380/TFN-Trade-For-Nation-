/// Secure on-device storage for the current auth session's Bearer token.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Persists the auth token so a logged-in session can survive an app
/// restart. Only written when the user asked to be remembered — see
/// `auth_provider.dart`'s `login`/`verifySignupOtp`.
///
/// An interface (rather than a concrete class) so widget tests can override
/// [sessionStorageProvider] with an in-memory fake instead of touching the
/// real secure-storage platform channel.
abstract class SessionStorage {
  /// Saves [token] to secure storage.
  Future<void> saveToken(String token);

  /// Reads the persisted token, or `null` if no session was saved.
  Future<String?> readToken();

  /// Removes the persisted token (called on logout).
  Future<void> clearToken();
}

/// Real [SessionStorage] backed by [FlutterSecureStorage].
class SecureSessionStorage implements SessionStorage {
  static const _tokenKey = 'auth_token';

  final FlutterSecureStorage _storage;

  /// Constructs a [SecureSessionStorage], optionally with a custom
  /// [FlutterSecureStorage].
  SecureSessionStorage({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  @override
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  @override
  Future<String?> readToken() => _storage.read(key: _tokenKey);

  @override
  Future<void> clearToken() => _storage.delete(key: _tokenKey);
}

/// Provider exposing the [SessionStorage] the app should use.
///
/// Overridden with an in-memory fake in widget tests.
final sessionStorageProvider =
    Provider<SessionStorage>((ref) => SecureSessionStorage());
