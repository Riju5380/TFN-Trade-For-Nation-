import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/watchlist_item_model.dart';

/// Data access for the user's watchlist
/// (docs/paper-trading/PHASE_1_Foundation.md §3 and §9).
///
/// An interface so widget tests can swap in a fake instead of the network.
abstract class WatchlistRepository {
  /// `GET /paper-trading/watchlist` — every starred instrument with its latest
  /// price, oldest first. Not paginated.
  Future<WatchlistResult> fetchWatchlist({required String token});

  /// `POST /paper-trading/watchlist {instrument_id}` — adds an instrument.
  /// Answers `201` for a new one and `200` if it was already there (even when
  /// the list is full). A full list is `422 watchlist_full`.
  Future<WatchlistItem> add({required String token, required int instrumentId});

  /// `DELETE /paper-trading/watchlist/{instrumentId}` — removes by the
  /// INSTRUMENT id. Answers `204` with an empty body, even if it was not there.
  Future<void> remove({required String token, required int instrumentId});
}

/// Real [WatchlistRepository] talking to the Laravel backend.
class ApiWatchlistRepository implements WatchlistRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiWatchlistRepository(this._client);

  @override
  Future<WatchlistResult> fetchWatchlist({required String token}) async {
    final json = await _client.get('/paper-trading/watchlist', token: token);
    return WatchlistResult.fromJson(json);
  }

  @override
  Future<WatchlistItem> add({
    required String token,
    required int instrumentId,
  }) async {
    final json = await _client.post(
      '/paper-trading/watchlist',
      body: {'instrument_id': instrumentId},
      token: token,
    );
    return WatchlistItem.fromJson(
      Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  @override
  Future<void> remove({
    required String token,
    required int instrumentId,
  }) async {
    await _client.delete(
      '/paper-trading/watchlist/$instrumentId',
      token: token,
    );
  }
}

/// Provider exposing the [WatchlistRepository]. Overridden in widget tests.
final watchlistRepositoryProvider = Provider<WatchlistRepository>(
  (ref) => ApiWatchlistRepository(ref.watch(apiClientProvider)),
);
