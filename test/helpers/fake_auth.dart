/// Test doubles for the Auth feature — no real network or secure-storage
/// platform channel touched by any widget test that uses these.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/core/storage/session_storage.dart';
import 'package:tfn/features/auth/models/signup_payload_model.dart';
import 'package:tfn/features/auth/models/user_model.dart';
import 'package:tfn/features/auth/repository/auth_repository.dart';

/// Canned user returned by [FakeAuthRepository]'s happy-path responses.
final testUser = User(
  id: 1,
  name: 'Priya Singh',
  username: 'priya_singh',
  email: 'priya@example.com',
  phoneNumber: '+919876543210',
  phoneVerifiedAt: DateTime(2026, 1, 1),
  isActive: true,
);

/// In-memory [AuthRepository] fake. Defaults to a happy path for every
/// method — set a `*Error` field to make that one call throw instead.
class FakeAuthRepository implements AuthRepository {
  /// Set to make [signUp] throw instead of succeeding.
  ApiException? signUpError;

  /// Set to make [verifySignupOtp] throw instead of succeeding.
  ApiException? verifyOtpError;

  /// Set to make [login] throw instead of succeeding.
  ApiException? loginError;

  /// Set to make [requestPasswordResetOtp] throw instead of succeeding.
  ApiException? requestPasswordResetOtpError;

  /// Set to make [resetPassword] throw instead of succeeding.
  ApiException? resetPasswordError;

  /// The most recent payload a screen submitted to [signUp].
  SignupPayload? lastSignUpPayload;

  @override
  Future<bool> checkUsernameAvailability(String username) async {
    // Anything containing "taken" is unavailable, so tests can exercise the
    // "taken + suggestions" branch deterministically without a real backend.
    return !username.contains('taken');
  }

  @override
  Future<void> signUp(SignupPayload payload) async {
    lastSignUpPayload = payload;
    if (signUpError != null) throw signUpError!;
  }

  @override
  Future<AuthSession> verifySignupOtp(
      {required String phoneNumber, required String code}) async {
    if (verifyOtpError != null) throw verifyOtpError!;
    return AuthSession(user: testUser, token: 'test-token');
  }

  @override
  Future<AuthSession> login({
    required String identifier,
    required String password,
    required bool remember,
    required String deviceName,
  }) async {
    if (loginError != null) throw loginError!;
    return AuthSession(user: testUser, token: 'test-token');
  }

  @override
  Future<void> logout(String token) async {}

  @override
  Future<User> getCurrentUser(String token) async => testUser;

  @override
  Future<void> requestPasswordResetOtp(String identifier) async {
    if (requestPasswordResetOtpError != null) {
      throw requestPasswordResetOtpError!;
    }
  }

  @override
  Future<void> resetPassword({
    required String identifier,
    required String code,
    required String password,
    required String passwordConfirmation,
  }) async {
    if (resetPasswordError != null) throw resetPasswordError!;
  }
}

/// In-memory [SessionStorage] fake.
class FakeSessionStorage implements SessionStorage {
  /// The currently "persisted" token, or `null` for a logged-out session.
  String? token;

  @override
  Future<void> saveToken(String newToken) async => token = newToken;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> clearToken() async => token = null;
}

/// Provider overrides for a test that should start logged out (lands on `/login`).
List<Override> loggedOutAuthOverrides({FakeAuthRepository? repository}) {
  return [
    authRepositoryProvider
        .overrideWithValue(repository ?? FakeAuthRepository()),
    sessionStorageProvider.overrideWithValue(FakeSessionStorage()),
  ];
}

/// Provider overrides for a test that should start already logged in (lands on `/home`).
List<Override> loggedInAuthOverrides({FakeAuthRepository? repository}) {
  return [
    authRepositoryProvider
        .overrideWithValue(repository ?? FakeAuthRepository()),
    sessionStorageProvider
        .overrideWithValue(FakeSessionStorage()..token = 'test-token'),
  ];
}
