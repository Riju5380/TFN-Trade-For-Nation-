import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/instrument_model.dart';
import '../models/paged_result_model.dart';
import '../models/underlying_model.dart';

/// Data access for the Market's instrument lists
/// (docs/paper-trading/PHASE_1_Foundation.md §3, `GET /instruments`).
///
/// An interface so widget tests can swap in a fake instead of the network.
abstract class InstrumentsRepository {
  /// `GET /paper-trading/instruments` — browse or search one segment.
  ///
  /// [query] matches symbol/name (prefix matches first). A disabled segment
  /// answers `403 segment_disabled`, which surfaces as an `ApiException`.
  /// This endpoint shares a 60-per-minute limit with prices and detail, so
  /// callers must debounce typing.
  Future<PagedResult<Instrument>> fetchInstruments({
    required String token,
    required String segment,
    String? query,
    int page = 1,
    int perPage = 100,
    String? underlying,
    String? expiry,
    String? type,
  });

  /// `GET /underlyings?segment=` — what contracts can be browsed in a
  /// segment, with the expiry dates available (futures: PHASE_3 §3).
  Future<List<Underlying>> fetchUnderlyings({
    required String token,
    required String segment,
  });
}

/// Real [InstrumentsRepository] talking to the Laravel backend.
class ApiInstrumentsRepository implements InstrumentsRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiInstrumentsRepository(this._client);

  @override
  Future<PagedResult<Instrument>> fetchInstruments({
    required String token,
    required String segment,
    String? query,
    int page = 1,
    int perPage = 100,
    String? underlying,
    String? expiry,
    String? type,
  }) async {
    final json = await _client.get(
      '/paper-trading/instruments',
      query: {
        'segment': segment,
        if (underlying != null) 'underlying': underlying,
        if (expiry != null) 'expiry': expiry,
        if (type != null) 'type': type,
        if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
        'page': '$page',
        'per_page': '$perPage',
      },
      token: token,
    );
    return PagedResult.fromJson(json, Instrument.fromApi);
  }

  @override
  Future<List<Underlying>> fetchUnderlyings({
    required String token,
    required String segment,
  }) async {
    final json = await _client.get(
      '/paper-trading/underlyings',
      query: {'segment': segment},
      token: token,
    );
    return [
      for (final row in (json['underlyings'] as List? ?? const []))
        Underlying.fromJson(row as Map<String, dynamic>),
    ];
  }
}

/// Provider exposing the [InstrumentsRepository]. Overridden in widget tests.
final instrumentsRepositoryProvider = Provider<InstrumentsRepository>(
  (ref) => ApiInstrumentsRepository(ref.watch(apiClientProvider)),
);
