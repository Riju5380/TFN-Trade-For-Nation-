import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Holds the current search query typed into the Market tab's shared search
/// bar (see REQUIREMENTS.md §2b).
///
/// Watched by the Watchlist/Futures/Options/Commodity screens so each one
/// filters its own instrument list by symbol or name as the user types,
/// without the search bar needing to know which segment is active.
final marketSearchQueryProvider = StateProvider<String>((ref) => '');

/// How long the search text must stay unchanged before a server search runs.
///
/// WHY: `GET /instruments` is rate-limited to 60 requests a minute, shared
/// with prices and detail (API_INDEX §6). Searching on every letter would burn
/// the budget, so we wait for a short pause in typing.
const Duration marketSearchDebounce = Duration(milliseconds: 400);

/// Republishes [marketSearchQueryProvider] only after the user stops typing.
///
/// Screens that hit the server (the Equity tab) watch THIS, not the raw text,
/// so a burst of keystrokes causes one request. Clearing the box applies at
/// once — going back to the full list should feel instant.
///
/// A [StateNotifier] is used because the value changes later, on a timer,
/// which a plain `Provider` cannot do.
class DebouncedSearchNotifier extends StateNotifier<String> {
  Timer? _timer;

  /// Starts at [initial] (the current text) and follows [source] changes.
  DebouncedSearchNotifier(String initial) : super(initial);

  /// Called with every new raw search text.
  void onQueryChanged(String next) {
    _timer?.cancel();
    if (next.trim().isEmpty) {
      state = next;
      return;
    }
    _timer = Timer(marketSearchDebounce, () {
      if (mounted) state = next;
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

/// The debounced search text. See [DebouncedSearchNotifier].
final debouncedMarketSearchProvider =
    StateNotifierProvider.autoDispose<DebouncedSearchNotifier, String>((ref) {
  final notifier = DebouncedSearchNotifier(ref.read(marketSearchQueryProvider));
  ref.listen<String>(
    marketSearchQueryProvider,
    (previous, next) => notifier.onQueryChanged(next),
  );
  return notifier;
});
