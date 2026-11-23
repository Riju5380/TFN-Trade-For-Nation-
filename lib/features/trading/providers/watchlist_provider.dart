import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/instrument_model.dart';
import '../models/watchlist_item_model.dart';
import '../repository/watchlist_repository.dart';
import 'price_store_provider.dart';

/// What the Watchlist tab and every star button need to draw.
class WatchlistState {
  /// The starred instruments, oldest first.
  final List<WatchlistItem> items;

  /// The most instruments the server allows on the watchlist.
  final int maxSize;

  /// True while the list is being (re)loaded.
  final bool isLoading;

  /// True once the first load has finished, successfully or not.
  final bool hasLoaded;

  /// Readable message from the last failed load, or `null`.
  final String? error;

  /// Constructs a [WatchlistState].
  const WatchlistState({
    this.items = const [],
    this.maxSize = 50,
    this.isLoading = false,
    this.hasLoaded = false,
    this.error,
  });

  /// True when the instrument with [instrumentId] is on the watchlist. A `null`
  /// id (a mock instrument with no server record) is never on it.
  bool contains(int? instrumentId) =>
      instrumentId != null && items.any((i) => i.instrumentId == instrumentId);
}

/// The user's real, server-side watchlist.
///
/// Replaces the old in-memory list of symbols that was seeded with made-up
/// defaults. Everything is keyed by the server's `instrument_id`, so only
/// instruments that exist on the server (today: equity) can be starred.
///
/// Starring is **optimistic**: the star flips at once and the request runs in
/// the background; if the server refuses (list full, offline) the star flips
/// back and the user gets a message. That keeps taps feeling instant.
class WatchlistNotifier extends StateNotifier<WatchlistState> {
  final WatchlistRepository _repository;
  final Ref _ref;

  /// Instrument ids with a request in flight, so a double tap on the same star
  /// cannot send two requests that race each other.
  final Set<int> _busy = {};

  /// Constructs the notifier and loads the watchlist straight away.
  WatchlistNotifier(this._repository, this._ref)
      : super(const WatchlistState()) {
    load();
  }

  /// Fetches `GET /watchlist`. With [silent] true an already-loaded list stays
  /// on screen and a failure is ignored.
  Future<void> load({bool silent = false}) async {
    final token = _ref.read(authProvider).token;
    if (token == null) return;
    final quiet = silent && state.hasLoaded;
    if (!quiet) {
      state = WatchlistState(
        items: state.items,
        maxSize: state.maxSize,
        isLoading: true,
        hasLoaded: state.hasLoaded,
      );
    }
    try {
      final result = await _repository.fetchWatchlist(token: token);
      if (!mounted) return;
      // Freshly loaded REST prices become the base; the next ticks lay over
      // them (an old tick must not hide a newer REST price).
      _ref
          .read(priceStoreProvider.notifier)
          .forget(result.items.map((item) => item.instrumentId));
      state = WatchlistState(
        items: result.items,
        maxSize: result.maxSize,
        hasLoaded: true,
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return;
      }
      _loadFailed(e.message, quiet);
    } catch (_) {
      if (!mounted) return;
      _loadFailed('Could not reach the server. Check your connection.', quiet);
    }
  }

  /// Keeps what is on screen and records the error, unless the refresh was
  /// silent (then the failure is ignored).
  void _loadFailed(String message, bool quiet) {
    state = WatchlistState(
      items: state.items,
      maxSize: state.maxSize,
      hasLoaded: true,
      error: quiet ? null : message,
    );
  }

  /// Adds [instrument] to the watchlist, or removes it if it is already there.
  ///
  /// Returns `null` on success, or a readable message when it did not work
  /// (the star has already been flipped back by then). A tap while the same
  /// instrument is still being processed is ignored.
  Future<String?> toggle(Instrument instrument) async {
    final id = instrument.id;
    if (id == null) return 'This instrument cannot be added yet.';
    final token = _ref.read(authProvider).token;
    if (token == null || !_busy.add(id)) return null;

    try {
      return state.contains(id)
          ? await _remove(token, id)
          : await _add(token, instrument, id);
    } finally {
      _busy.remove(id);
    }
  }

  /// Optimistically adds, then confirms with the server (and swaps in the
  /// server's row); on failure takes the placeholder back out.
  Future<String?> _add(String token, Instrument instrument, int id) async {
    final placeholder = WatchlistItem(
      id: 0,
      instrumentId: id,
      instrument: instrument,
      addedAt: DateTime.now(),
    );
    _setItems([...state.items, placeholder]);
    try {
      final saved = await _repository.add(token: token, instrumentId: id);
      if (!mounted) return null;
      _setItems([
        for (final item in state.items)
          if (item.instrumentId == id) saved else item,
      ]);
      return null;
    } on ApiException catch (e) {
      return _undoAdd(id, e);
    } catch (_) {
      return _undoAdd(id, null);
    }
  }

  /// Takes the optimistic placeholder back out and explains why.
  Future<String> _undoAdd(int id, ApiException? error) async {
    if (mounted) {
      _setItems([
        for (final item in state.items)
          if (item.instrumentId != id) item,
      ]);
    }
    if (error?.statusCode == 401) {
      await _ref.read(authProvider.notifier).logout();
    }
    // The server's own text for a full list names the limit
    // ("Your watchlist is full (50 instruments).").
    return error?.message ??
        'Could not update your watchlist. Check your connection.';
  }

  /// Optimistically removes, then confirms; on failure puts the row back in
  /// its old position.
  Future<String?> _remove(String token, int id) async {
    final before = state.items;
    _setItems([
      for (final item in before)
        if (item.instrumentId != id) item,
    ]);
    try {
      await _repository.remove(token: token, instrumentId: id);
      return null;
    } on ApiException catch (e) {
      if (mounted) _setItems(before);
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
      }
      return e.message;
    } catch (_) {
      if (mounted) _setItems(before);
      return 'Could not update your watchlist. Check your connection.';
    }
  }

  /// Replaces the item list, keeping the other state fields.
  void _setItems(List<WatchlistItem> items) {
    state = WatchlistState(
      items: items,
      maxSize: state.maxSize,
      hasLoaded: state.hasLoaded,
      error: state.error,
    );
  }
}

/// The user's watchlist. Watches the login token so signing in as someone else
/// starts from a clean list, and loads straight away.
final watchlistProvider =
    StateNotifierProvider<WatchlistNotifier, WatchlistState>((ref) {
  ref.watch(authProvider.select((auth) => auth.token));
  return WatchlistNotifier(ref.watch(watchlistRepositoryProvider), ref);
});
