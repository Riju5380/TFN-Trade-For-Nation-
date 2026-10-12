/// Riverpod provider for live username-availability checking on Signup.
///
/// `GET /check-username` (see `docs/FLUTTER_APP_API_GUIDE.md` §5.1) only returns
/// `{available: bool}` — no suggestions. To satisfy REQUIREMENTS.md §1's
/// "suggest available alternatives if taken" ask, this notifier generates a
/// couple of candidate usernames itself and checks each one.
library;

import 'dart:async';
import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repository/auth_repository.dart';

/// Where a username-availability check currently stands.
enum UsernameAvailability {
  /// Nothing typed yet.
  idle,

  /// Debounce timer running or request in flight.
  checking,

  /// The exact username typed is free to take.
  available,

  /// The exact username typed is taken — [UsernameAvailabilityState.suggestions]
  /// holds alternatives that ARE available.
  taken,

  /// The availability check itself failed (network error, etc).
  error,
}

/// Current state of the username-availability check.
class UsernameAvailabilityState {
  /// Where the check stands.
  final UsernameAvailability status;

  /// Available alternative usernames, only populated when [status] is
  /// [UsernameAvailability.taken].
  final List<String> suggestions;

  /// Constructs a [UsernameAvailabilityState].
  const UsernameAvailabilityState(
      {this.status = UsernameAvailability.idle, this.suggestions = const []});
}

/// Debounces keystrokes and calls `GET /check-username` at most once per
/// pause in typing, so we don't fire a request on every keypress.
class UsernameAvailabilityNotifier
    extends StateNotifier<UsernameAvailabilityState> {
  final AuthRepository _repository;
  final _random = Random();
  Timer? _debounce;

  /// Constructs a [UsernameAvailabilityNotifier].
  UsernameAvailabilityNotifier(this._repository)
      : super(const UsernameAvailabilityState());

  /// Call this on every keystroke in the username field.
  void onUsernameChanged(String username) {
    _debounce?.cancel();
    final trimmed = username.trim();

    if (trimmed.isEmpty) {
      state = const UsernameAvailabilityState();
      return;
    }

    state =
        const UsernameAvailabilityState(status: UsernameAvailability.checking);
    _debounce = Timer(const Duration(milliseconds: 400), () => _check(trimmed));
  }

  /// Checks [username] and, if taken, generates + checks a couple of
  /// alternatives so the UI can offer real, available suggestions.
  Future<void> _check(String username) async {
    try {
      final isAvailable = await _repository.checkUsernameAvailability(username);
      if (isAvailable) {
        state = const UsernameAvailabilityState(
            status: UsernameAvailability.available);
        return;
      }
      final suggestions = await _findAvailableSuggestions(username);
      state = UsernameAvailabilityState(
          status: UsernameAvailability.taken, suggestions: suggestions);
    } catch (_) {
      state =
          const UsernameAvailabilityState(status: UsernameAvailability.error);
    }
  }

  /// Tries a few `<username><digits>` candidates against the same endpoint,
  /// keeping the first two that come back available.
  Future<List<String>> _findAvailableSuggestions(String username) async {
    final found = <String>[];
    for (var attempt = 0; attempt < 4 && found.length < 2; attempt++) {
      final candidate = '$username${_random.nextInt(9000) + 100}';
      if (await _repository.checkUsernameAvailability(candidate)) {
        found.add(candidate);
      }
    }
    return found;
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}

/// Provider exposing the username-availability check for the Signup screen.
final usernameAvailabilityProvider = StateNotifierProvider.autoDispose<
    UsernameAvailabilityNotifier, UsernameAvailabilityState>((ref) {
  return UsernameAvailabilityNotifier(ref.watch(authRepositoryProvider));
});
