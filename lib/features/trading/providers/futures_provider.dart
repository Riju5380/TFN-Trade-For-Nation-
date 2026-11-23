import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/instrument_model.dart';
import '../models/underlying_model.dart';
import '../repository/instruments_repository.dart';
import 'price_store_provider.dart';

/// Logs the user out on a dead token, then rethrows so the screen shows the
/// error. (A switched-off segment, `403 segment_disabled`, is rethrown too.)
Future<T> _call<T>(Ref ref, Future<T> Function(String token) request) async {
  final token = ref.read(authProvider).token;
  if (token == null) throw StateError('Not signed in');
  try {
    return await request(token);
  } on ApiException catch (e) {
    if (e.statusCode == 401) {
      await ref.read(authProvider.notifier).logout();
    }
    rethrow;
  }
}

/// The underlyings that have contracts in a segment (NIFTY, RELIANCE…), with
/// their expiry dates — the first level of browsing futures.
///
/// The family key is the segment (`futures`). `autoDispose` so leaving the tab
/// frees it; pull-to-refresh invalidates it.
final underlyingsProvider =
    FutureProvider.autoDispose.family<List<Underlying>, String>((ref, segment) {
  return _call(
    ref,
    (token) => ref
        .read(instrumentsRepositoryProvider)
        .fetchUnderlyings(token: token, segment: segment),
  );
});

/// Which contracts to load: one underlying at one expiry date.
typedef FuturesQuery = ({String underlying, String expiry});

/// The futures contracts of one underlying at one expiry (`type=FUT`), the
/// second level of browsing. Usually one contract, so one page is enough.
///
/// The REST price of each contract becomes the base again; live ticks from the
/// `prices.futures` channel then lie over it (same rule as the equity list).
final futuresContractsProvider = FutureProvider.autoDispose
    .family<List<Instrument>, FuturesQuery>((ref, query) async {
  final page = await _call(
    ref,
    (token) => ref.read(instrumentsRepositoryProvider).fetchInstruments(
          token: token,
          segment: 'futures',
          underlying: query.underlying,
          expiry: query.expiry,
          type: 'FUT',
        ),
  );
  ref
      .read(priceStoreProvider.notifier)
      .forget(page.items.map((instrument) => instrument.id));
  return page.items;
});
