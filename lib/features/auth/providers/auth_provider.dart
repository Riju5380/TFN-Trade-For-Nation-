/// Riverpod provider for the app's authentication session.
///
/// Replaces the Phase 1 in-memory `displayName` stand-in with a real session
/// backed by `AuthRepository` (see `docs/FLUTTER_APP_API_GUIDE.md`) and persisted
/// via `SessionStorage`.
library;

import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/session_storage.dart';
import '../models/signup_payload_model.dart';
import '../models/user_model.dart';
import '../repository/auth_repository.dart';

/// Where the current session stands.
enum AuthStatus {
  /// Still checking for a persisted session on app launch — shows the splash screen.
  unknown,

  /// A user is logged in.
  authenticated,

  /// No user is logged in.
  unauthenticated,
}

/// The current auth session.
class AuthState {
  /// Where the session stands right now.
  final AuthStatus status;

  /// The logged-in user, or `null` when not [AuthStatus.authenticated].
  final User? user;

  /// The current Bearer token, or `null` when not [AuthStatus.authenticated].
  final String? token;

  /// Constructs an [AuthState].
  const AuthState({required this.status, this.user, this.token});

  /// The initial state, before a session-restore check has run.
  const AuthState.unknown() : this(status: AuthStatus.unknown);

  /// Copies this state with a new [status]/[user]/[token].
  AuthState copyWith({AuthStatus? status, User? user, String? token}) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      token: token ?? this.token,
    );
  }
}

/// [StateNotifier] managing the [AuthState] for the whole app.
///
/// Every method here talks to [AuthRepository] and, where the API doc calls
/// for it, [SessionStorage] — screens should never call those two directly.
class AuthNotifier extends StateNotifier<AuthState> {
  final AuthRepository _repository;
  final SessionStorage _sessionStorage;

  /// Constructs an [AuthNotifier] with no session restored yet.
  AuthNotifier(this._repository, this._sessionStorage)
      : super(const AuthState.unknown());

  /// A stand-in device label sent as `device_name` on login — see
  /// `docs/FLUTTER_APP_API_GUIDE.md` §5.4. Only used to label the token; no
  /// "manage your devices" screen exists yet to show it.
  String get _deviceName => 'TFN Flutter App (${Platform.operatingSystem})';

  /// Checks for a persisted token on app launch and validates it against
  /// `GET /user`. Called once from [SplashScreen]'s `initState`.
  Future<void> restoreSession() async {
    final token = await _sessionStorage.readToken();
    if (token == null) {
      state = const AuthState(status: AuthStatus.unauthenticated);
      return;
    }

    try {
      final user = await _repository.getCurrentUser(token);
      state =
          AuthState(status: AuthStatus.authenticated, user: user, token: token);
    } on ApiException {
      // Token expired or revoked (401) — per the doc, don't try to silently
      // refresh, just fall back to logged-out.
      await _sessionStorage.clearToken();
      state = const AuthState(status: AuthStatus.unauthenticated);
    }
  }

  /// Submits a new registration. Throws [ApiException] on validation failure
  /// (duplicate email/username/phone, weak password, terms not accepted).
  Future<void> signUp(SignupPayload payload) => _repository.signUp(payload);

  /// Reports the signup OTP as verified — [accessToken] is what MSG91's
  /// `verifyOTP` handed back after confirming the code was correct (see
  /// `otp_screen.dart`); the backend independently re-verifies it with
  /// MSG91 before logging the user in for real (`docs/FLUTTER_APP_API_GUIDE.md`
  /// §3). The token this returns never expires, so it's always persisted.
  Future<void> verifySignupOtp(
      {required String phoneNumber, required String accessToken}) async {
    final session = await _repository.verifySignupOtp(
        phoneNumber: phoneNumber, accessToken: accessToken);
    await _sessionStorage.saveToken(session.token);
    state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
        token: session.token);
  }

  /// Logs in with an email or phone [identifier] + [password]. Persists the
  /// token only when [remember] is true — otherwise the session lasts only
  /// this app run, per the confirmed "Remember me" behavior.
  Future<void> login(
      {required String identifier,
      required String password,
      required bool remember}) async {
    final session = await _repository.login(
      identifier: identifier,
      password: password,
      remember: remember,
      deviceName: _deviceName,
    );
    if (remember) {
      await _sessionStorage.saveToken(session.token);
    }
    state = AuthState(
        status: AuthStatus.authenticated,
        user: session.user,
        token: session.token);
  }

  /// Logs the current session out — revokes the token on the backend and
  /// clears any persisted copy, then flips to unauthenticated.
  Future<void> logout() async {
    final token = state.token;
    if (token != null) {
      await _repository.logout(token);
    }
    await _sessionStorage.clearToken();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  /// Requests a password-reset OTP for the given email/phone [identifier].
  Future<void> requestPasswordResetOtp(String identifier) =>
      _repository.requestPasswordResetOtp(identifier);

  /// Submits the new password together with either [code] (email — checked
  /// by the backend itself) or [accessToken] (phone via MSG91 — the backend
  /// independently re-verifies it), whichever the OTP screen resolved for
  /// this [identifier].
  Future<void> resetPassword({
    required String identifier,
    String? code,
    String? accessToken,
    required String password,
    required String passwordConfirmation,
  }) {
    return _repository.resetPassword(
      identifier: identifier,
      code: code,
      accessToken: accessToken,
      password: password,
      passwordConfirmation: passwordConfirmation,
    );
  }
}

/// Provider exposing the app's [AuthState] and [AuthNotifier].
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(
      ref.watch(authRepositoryProvider), ref.watch(sessionStorageProvider));
});
