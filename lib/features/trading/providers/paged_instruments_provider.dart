import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../models/paged_result_model.dart';
import '../models/instrument_model.dart';
import '../repository/instruments_repository.dart';
import 'live_instruments_provider.dart';
import 'paged_list_notifier.dart';
import 'price_store_provider.dart';

/// The message used when the server says the segment is switched off
/// (`403 segment_disabled`). The screen shows it as a calm note without Retry.
const String segmentUnavailableMessage =
    'This market is not available right now.';

/// One segment's instruments, loaded a page at a time as the user scrolls.
///
/// WHY: the server returns at most 100 rows per request, and the equity market
/// has far more shares, so a single request showed only the first 100. This
/// reuses [PagedListNotifier] (the same paging the Orders and Trades lists use),
/// so the list keeps its rows while it reloads and appends the next page when
/// the user nears the bottom.
///
/// The family key is the same record as [liveInstrumentsProvider]'s (segment +
/// debounced search text), so a new search starts again from page 1.
final pagedInstrumentsProvider = StateNotifierProvider.autoDispose.family<
    PagedListNotifier<Instrument>, PagedState<Instrument>, InstrumentQuery>(
  (ref, key) => PagedListNotifier<Instrument>(ref, (token, page) async {
    final PagedResult<Instrument> result;
    try {
      result = await ref.read(instrumentsRepositoryProvider).fetchInstruments(
            token: token,
            segment: key.segment,
            query: key.query,
            page: page,
          );
    } on ApiException catch (e) {
      // A switched-off segment is not an error to retry: give it a fixed
      // message the screen recognises ([segmentUnavailableMessage]).
      if (e.statusCode == 403 && e.body['reason'] == 'segment_disabled') {
        throw ApiException(
          statusCode: 403,
          message: segmentUnavailableMessage,
          body: e.body,
        );
      }
      rethrow;
    }
    // Freshly loaded REST prices become the base again; the next live ticks
    // lay over them (an old tick must not hide a newer REST price).
    ref
        .read(priceStoreProvider.notifier)
        .forget(result.items.map((instrument) => instrument.id));
    return result;
  }),
);
