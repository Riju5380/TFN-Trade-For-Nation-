/// Riverpod provider for the current session's authenticated display name.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the name to greet the user with on the Home screen.
///
/// Phase 1 note: this is in-memory only (no persistence, no backend) — it
/// exists purely so Home's greeting can reflect whoever just signed up or
/// logged in during this session. Phase 2 will replace it with the real
/// authenticated user profile fetched from the Laravel API.
class AuthState {
  /// Name to display in the Home screen greeting, or `null` before any
  /// signup/login has happened this session.
  final String? displayName;

  /// Constructs an [AuthState].
  const AuthState({this.displayName});
}

/// [StateNotifier] managing the [AuthState] for the current session.
class AuthNotifier extends StateNotifier<AuthState> {
  /// Constructs an [AuthNotifier] with no display name set.
  AuthNotifier() : super(const AuthState());

  /// Sets the display name shown on Home, called after Signup or Login.
  ///
  /// Blank input clears the name back to `null` so callers can fall back to
  /// a generic greeting instead of showing an empty name.
  void setDisplayName(String name) {
    final trimmed = name.trim();
    state = AuthState(displayName: trimmed.isEmpty ? null : trimmed);
  }
}

/// Provider exposing the current session's [AuthState].
final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier();
});
