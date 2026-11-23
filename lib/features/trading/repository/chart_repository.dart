import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../models/candle_model.dart';

/// Data access for an instrument's detail page: bid/ask and chart settings, candles and Day's
/// Targets (docs/paper-trading/PHASE_1_Foundation.md §3 and §9).
///
/// An interface so widget tests can swap in a fake instead of the network.
/// These calls share the 60-per-minute budget with the instrument list, so a
/// screen should ask once and cache (the providers do).
abstract class ChartRepository {
  /// `GET /instruments/{id}` — the instrument's best bid and ask, its chart
  /// settings (which intervals it supports) and order limits. Bid and ask have
  /// no realtime channel, so the app re-reads this every few seconds while the
  /// detail page is open.
  Future<InstrumentDetail> fetchInstrumentDetail({
    required String token,
    required int instrumentId,
  });

  /// `GET /instruments/{id}/candles?interval=&from=&to=` — candles oldest
  /// first. `from`/`to` are inclusive IST dates sent as `YYYY-MM-DD`. No data
  /// is a normal `200` with an empty list (an empty chart, not an error). The
  /// window is limited to 90 days for intraday and 3650 for `day`.
  Future<List<Candle>> fetchCandles({
    required String token,
    required int instrumentId,
    required String interval,
    required DateTime from,
    required DateTime to,
  });

  /// `GET /instruments/{id}/day-targets` — the pivot ladder, or `null` when
  /// the server has no previous trading day for this instrument
  /// (`404 no_previous_day_data`).
  Future<DayTargets?> fetchDayTargets({
    required String token,
    required int instrumentId,
  });
}

/// Real [ChartRepository] talking to the Laravel backend.
class ApiChartRepository implements ChartRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiChartRepository(this._client);

  /// `2026-11-23` — the date format the candles endpoint expects.
  static String _date(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Future<InstrumentDetail> fetchInstrumentDetail({
    required String token,
    required int instrumentId,
  }) async {
    final json = await _client.get(
      '/paper-trading/instruments/$instrumentId',
      token: token,
    );
    final data = json['data'];
    return data is Map
        ? InstrumentDetail.fromJson(Map<String, dynamic>.from(data))
        : InstrumentDetail.fallback;
  }

  @override
  Future<List<Candle>> fetchCandles({
    required String token,
    required int instrumentId,
    required String interval,
    required DateTime from,
    required DateTime to,
  }) async {
    final json = await _client.get(
      '/paper-trading/instruments/$instrumentId/candles',
      query: {'interval': interval, 'from': _date(from), 'to': _date(to)},
      token: token,
    );
    // Unusable rows are skipped; the server sends them oldest first already.
    return (json['candles'] as List? ?? [])
        .map(Candle.tryParse)
        .whereType<Candle>()
        .toList();
  }

  @override
  Future<DayTargets?> fetchDayTargets({
    required String token,
    required int instrumentId,
  }) async {
    try {
      final json = await _client.get(
        '/paper-trading/instruments/$instrumentId/day-targets',
        token: token,
      );
      return DayTargets.fromJson(json);
    } on ApiException catch (e) {
      // No previous trading day yet (a new listing): not an error, just "no
      // targets" — the card says so.
      if (e.statusCode == 404 && e.body['reason'] == 'no_previous_day_data') {
        return null;
      }
      rethrow;
    }
  }
}

/// Provider exposing the [ChartRepository]. Overridden in widget tests.
final chartRepositoryProvider = Provider<ChartRepository>(
  (ref) => ApiChartRepository(ref.watch(apiClientProvider)),
);
