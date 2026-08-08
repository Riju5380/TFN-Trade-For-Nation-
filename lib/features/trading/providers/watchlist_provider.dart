import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Riverpod [StateNotifier] tracking which instrument symbols are on the
/// user's watchlist.
///
/// Phase 1: dummy in-memory state only, seeded with a few default symbols so
/// the Watchlist tab isn't empty on first load. Real per-user, multi-list
/// persistence (REQUIREMENTS.md §2's "Multiple, customizable watchlists"
/// requirement) is Phase 5 backend work.
class WatchlistNotifier extends StateNotifier<Set<String>> {
  /// Constructs a [WatchlistNotifier] seeded with a few default symbols.
  WatchlistNotifier()
      : super(const {
          'NIFTY24DECFUT',
          'GOLD24DECFUT',
          'NIFTY24DEC24000CE',
        });

  /// Adds [symbol] to the watchlist if absent, removes it if already present.
  void toggle(String symbol) {
    final next = Set<String>.from(state);
    if (!next.remove(symbol)) {
      next.add(symbol);
    }
    state = next;
  }
}

/// Riverpod provider for the user's current watchlist symbol set.
final watchlistProvider =
    StateNotifierProvider<WatchlistNotifier, Set<String>>((ref) {
  return WatchlistNotifier();
});
