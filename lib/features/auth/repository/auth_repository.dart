/// Repository layer for the Auth feature.
///
/// Per ARCHITECTURE.md, the `repository/` layer is the only place that
/// talks to the backend/API — screens and providers go through
/// [AuthRepository] and never call [ApiClient] directly. This makes it easy
/// to swap in a fake implementation for widget tests (see `authRepositoryProvider`)
/// without touching the real network.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/signup_payload_model.dart';
import '../models/user_model.dart';

/// The result of a successful login/signup-verification: the user profile
/// plus the Bearer token to store and send on future requests.
class AuthSession {
  /// The now-authenticated user.
  final User user;

  /// The Bearer token — see `docs/FLUTTER_APP_API_GUIDE.md` §4.
  final String token;

  /// Constructs an [AuthSession].
  const AuthSession({required this.user, required this.token});
}

/// Everything the Auth screens need from the backend.
///
/// One method per endpoint documented in `docs/FLUTTER_APP_API_GUIDE.md` §5.1–5.6.
abstract class AuthRepository {
  /// `GET /check-username` (§5.1) — no auth required.
  Future<bool> checkUsernameAvailability(String username);

  /// `POST /register` (§5.2) — creates an unverified account; no token yet.
  Future<void> signUp(SignupPayload payload);

  /// `POST /register/verify-otp` (§5.3) — logs the user in for the first
  /// time. Signup is always phone, so [accessToken] is the token MSG91's
  /// widget already confirmed correct — the backend independently
  /// re-verifies it with MSG91 itself before trusting it (see
  /// `docs/FLUTTER_APP_API_GUIDE.md` §3).
  Future<AuthSession> verifySignupOtp({
    required String phoneNumber,
    required String accessToken,
  });

  /// `POST /login` (§5.4).
  Future<AuthSession> login({
    required String identifier,
    required String password,
    required bool remember,
    required String deviceName,
  });

  /// `POST /logout` (§5.5) — revokes only the token used to call this.
  Future<void> logout(String token);

  /// `GET /user` (§5.6) — used to restore a session on app launch.
  Future<User> getCurrentUser(String token);

  /// `POST /forgot-password/otp` (§5.7).
  Future<void> requestPasswordResetOtp(String identifier);

  /// `POST /forgot-password/reset` (§5.8) — sets the new password. Exactly
  /// one of [code] (email identifier — MSG91's widget is phone-only, so
  /// email always uses this, checked by the backend itself) or
  /// [accessToken] (phone identifier via MSG91, independently re-verified
  /// by the backend) must be provided. The user is not automatically
  /// logged in after.
  Future<void> resetPassword({
    required String identifier,
    String? code,
    String? accessToken,
    required String password,
    required String passwordConfirmation,
  });
}

/// Real [AuthRepository] implementation, calling the backend via [ApiClient].
class ApiAuthRepository implements AuthRepository {
  final ApiClient _client;

  /// Constructs an [ApiAuthRepository] using [client] to make requests.
  ApiAuthRepository(this._client);

  @override
  Future<bool> checkUsernameAvailability(String username) async {
    final json =
        await _client.get('/check-username', query: {'username': username});
    return json['available'] as bool;
  }

  @override
  Future<void> signUp(SignupPayload payload) async {
    await _client.post('/register', body: {
      'name': payload.name,
      'username': payload.username,
      'email': payload.email,
      'phone_number': payload.phoneNumber,
      'password': payload.password,
      'password_confirmation': payload.passwordConfirmation,
      'terms_accepted': payload.termsAccepted,
    });
  }

  @override
  Future<AuthSession> verifySignupOtp({
    required String phoneNumber,
    required String accessToken,
  }) async {
    final json = await _client.post('/register/verify-otp', body: {
      'phone_number': phoneNumber,
      'access_token': accessToken,
    });
    return AuthSession(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      token: json['token'] as String,
    );
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
    required bool remember,
    required String deviceName,
  }) async {
    final json = await _client.post('/login', body: {
      'login': identifier,
      'password': password,
      'remember': remember,
      'device_name': deviceName,
    });
    return AuthSession(
      user: User.fromJson(json['user'] as Map<String, dynamic>),
      token: json['token'] as String,
    );
  }

  @override
  Future<void> logout(String token) async {
    await _client.post('/logout', token: token);
  }

  @override
  Future<User> getCurrentUser(String token) async {
    final json = await _client.get('/user', token: token);
    return User.fromJson(json);
  }

  @override
  Future<void> requestPasswordResetOtp(String identifier) async {
    await _client
        .post('/forgot-password/otp', body: {'identifier': identifier});
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    String? code,
    String? accessToken,
    required String password,
    required String passwordConfirmation,
  }) async {
    await _client.post('/forgot-password/reset', body: {
      'identifier': identifier,
      if (code != null) 'code': code,
      if (accessToken != null) 'access_token': accessToken,
      'password': password,
      'password_confirmation': passwordConfirmation,
    });
  }
}

/// Provider exposing the [AuthRepository] the app should use.
///
/// Overridden with a fake in widget tests so they don't hit the real
/// network — see `test/auth_ui_test.dart`.
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return ApiAuthRepository(ref.watch(apiClientProvider));
});
