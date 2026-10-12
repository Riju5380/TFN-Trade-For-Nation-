/// Riverpod provider for the signed-in user's Support ticket list.
///
/// See `docs/FLUTTER_APP_API_GUIDE.md` §5.31 and REQUIREMENTS.md §10 — a plain,
/// unpaginated list (a user's own ticket count is expected to stay small),
/// so this stays much simpler than News' paginated feed.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/support_ticket_model.dart';
import '../repository/support_repository.dart';

/// The Support ticket list's current state.
class SupportTicketsState {
  /// Tickets loaded so far, newest-first by `updated_at`.
  final List<SupportTicket> tickets;

  /// True while a fetch is in flight.
  final bool isLoading;

  /// The most recent fetch error message, or `null`.
  final String? error;

  /// Constructs a [SupportTicketsState].
  const SupportTicketsState({
    this.tickets = const [],
    this.isLoading = false,
    this.error,
  });

  /// Copies this state, replacing only the fields passed in. Pass
  /// [clearError] `true` to explicitly reset it to `null`.
  SupportTicketsState copyWith({
    List<SupportTicket>? tickets,
    bool? isLoading,
    String? error,
    bool clearError = false,
  }) {
    return SupportTicketsState(
      tickets: tickets ?? this.tickets,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

/// [StateNotifier] managing [SupportTicketsState] — the ticket list screen
/// watches this instead of calling [SupportRepository] directly.
class SupportTicketsNotifier extends StateNotifier<SupportTicketsState> {
  final SupportRepository _repository;
  final Ref _ref;

  /// Constructs a [SupportTicketsNotifier] and immediately loads the list.
  SupportTicketsNotifier(this._repository, this._ref)
      : super(const SupportTicketsState()) {
    refresh();
  }

  /// Fetches (or re-fetches) the signed-in user's own tickets. A no-op if
  /// no session is active yet.
  Future<void> refresh() async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final tickets = await _repository.fetchTickets(token: token);
      state = state.copyWith(tickets: tickets, isLoading: false);
    } on ApiException catch (e) {
      state = state.copyWith(isLoading: false, error: e.message);
    }
  }
}

/// Provider exposing the Support ticket list's [SupportTicketsState] and
/// [SupportTicketsNotifier].
final supportTicketsProvider =
    StateNotifierProvider<SupportTicketsNotifier, SupportTicketsState>((ref) {
  return SupportTicketsNotifier(ref.watch(supportRepositoryProvider), ref);
});
