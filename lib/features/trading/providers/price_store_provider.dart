import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/live_price_model.dart';

/// The app's single source of live prices: the newest tick for every
/// instrument the server has pushed, keyed by `instrument_id`.
///
/// WHY one shared store: the Equity list, the Watchlist, the instrument detail
/// page and the order ticket all show the same share. If each kept its own
/// price they could disagree. Instead everything reads from here and merges a
/// tick on top of what it loaded from REST (docs: "Merge into one price store
/// by id").
class PriceStoreNotifier extends StateNotifier<Map<int, LivePrice>> {
  /// Constructs an empty store.
  PriceStoreNotifier() : super(const {});

  /// Merges one `prices.updated` message (`{ts, prices: [...]}`) into the
  /// store. Only changed prices are sent, so entries not mentioned keep their
  /// old value. Malformed entries are skipped.
  void applyMessage(Map<String, dynamic> payload, {DateTime? now}) {
    final entries = payload['prices'];
    if (entries is! List) return;
    final received = now ?? DateTime.now();
    final updates = <int, LivePrice>{};
    for (final entry in entries) {
      final parsed = LivePrice.fromEntry(entry, received);
      if (parsed != null) updates[parsed.id] = parsed.price;
    }
    if (updates.isEmpty) return;
    // A new map with the old entries reused, so only rows whose entry actually
    // changed see a different value.
    state = {...state, ...updates};
  }

  /// Drops the stored ticks for [ids].
  ///
  /// Called when a list reloads from REST: the freshly loaded price becomes
  /// the base again, and the next tick lays over it. This stops an OLD tick
  /// from hiding a NEWER REST price.
  void forget(Iterable<int?> ids) {
    final remove = ids.whereType<int>().toSet();
    if (remove.isEmpty || !state.keys.any(remove.contains)) return;
    state = {
      for (final entry in state.entries)
        if (!remove.contains(entry.key)) entry.key: entry.value,
    };
  }

  /// Empties the store (after a reconnect, when ticks may have been missed).
  void clear() {
    if (state.isNotEmpty) state = const {};
  }
}

/// All live prices. Watches the login token so signing in as someone else
/// starts from an empty store.
final priceStoreProvider =
    StateNotifierProvider<PriceStoreNotifier, Map<int, LivePrice>>((ref) {
  ref.watch(authProvider.select((auth) => auth.token));
  return PriceStoreNotifier();
});

/// The newest live price of one instrument, or `null` if none has arrived (or
/// the instrument has no server id).
///
/// `select` makes a row rebuild only when ITS price changes, not on every
/// message that touches some other share.
final livePriceProvider = Provider.family<LivePrice?, int?>((ref, id) {
  if (id == null) return null;
  return ref.watch(priceStoreProvider.select((prices) => prices[id]));
});
