import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/instrument_model.dart';
import '../repository/instruments_repository.dart';
import 'price_store_provider.dart';

/// What to load: one segment, optionally narrowed by a search text.
///
/// A record is used as the provider's family key — records compare by value,
/// so asking twice for `(segment: 'equity', query: 'rel')` reuses one result.
typedef InstrumentQuery = ({String segment, String query});

/// Loads the instruments of one segment from the server.
///
/// `autoDispose` so leaving the tab frees the list. The search text in the key
/// should already be debounced (`debouncedMarketSearchProvider`) so typing
/// does not flood the rate-limited endpoint.
///
/// Errors are thrown so the screen's `AsyncValue` shows them; a 401 logs the
/// user out first. A `403 segment_disabled` is also thrown — the Equity tab
/// treats it as "nothing to show" because the tab itself disappears once
/// `/segments` is refreshed.
final liveInstrumentsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, InstrumentQuery>((ref, key) async {
  final token = ref.read(authProvider).token;
  if (token == null) return const [];

  try {
    final page = await ref.read(instrumentsRepositoryProvider).fetchInstruments(
          token: token,
          segment: key.segment,
          query: key.query,
        );
    // The freshly loaded REST prices become the base again; the next ticks
    // lay over them (an old tick must not hide a newer REST price).
    ref
        .read(priceStoreProvider.notifier)
        .forget(page.items.map((instrument) => instrument.id));
    return page.items;
  } on ApiException catch (e) {
    if (e.statusCode == 401) {
      await ref.read(authProvider.notifier).logout();
    }
    rethrow;
  }
});
