import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../models/candle_model.dart';
import '../repository/chart_repository.dart';
import '../utils/chart_series.dart';

/// What to load candles for: one instrument at one interval. A record is the
/// family key, so asking twice for the same pair reuses one result.
typedef CandleQuery = ({int instrumentId, String interval});

/// Logs the user out on a dead token, then rethrows so the screen shows the
/// error. Shared by the three chart providers below.
Future<T> _guard<T>(Ref ref, Future<T> Function(String token) call) async {
  final token = ref.read(authProvider).token;
  if (token == null) throw StateError('Not signed in');
  try {
    return await call(token);
  } on ApiException catch (e) {
    if (e.statusCode == 401) {
      await ref.read(authProvider.notifier).logout();
    }
    rethrow;
  }
}

/// How often the detail page re-reads the best bid and ask while it is open.
///
/// WHY a timer: bid and ask have no realtime channel (only the last price is
/// pushed), and the docs say not to poll — but this one value has no other way
/// to stay current. Every 10 s is 6 requests a minute, well inside the shared
/// 60-a-minute budget, and it only runs while the page is open.
const Duration instrumentDetailRefresh = Duration(seconds: 10);

/// The detail of one instrument: best bid and ask, chart settings, order limits.
///
/// It re-reads itself every [instrumentDetailRefresh] while something watches
/// it; the previous value stays on screen while the new one loads, so the
/// numbers change in place without flicker. If the detail cannot be loaded
/// (other than a dead login or a switched-off market) the standard chart
/// settings and no bid/ask are used, so the chart still works.
final instrumentDetailProvider =
    FutureProvider.autoDispose.family<InstrumentDetail, int>((ref, id) async {
  final timer = Timer(instrumentDetailRefresh, ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  try {
    return await _guard(
      ref,
      (token) => ref
          .read(chartRepositoryProvider)
          .fetchInstrumentDetail(token: token, instrumentId: id),
    );
  } on ApiException catch (e) {
    if (e.statusCode == 401 || e.body['reason'] == 'segment_disabled') {
      rethrow;
    }
    return InstrumentDetail.fallback;
  }
});

/// The chart settings (which intervals exist) of one instrument, taken from
/// [instrumentDetailProvider] so there is one request, not two.
final chartConfigProvider =
    Provider.autoDispose.family<AsyncValue<ChartConfig>, int>((ref, id) {
  return ref.watch(instrumentDetailProvider(id)).whenData((d) => d.chart);
});

/// The candles for one instrument at one interval, oldest first. An empty list
/// is a normal answer (no data yet) and draws an empty chart.
final candlesProvider =
    FutureProvider.autoDispose.family<List<Candle>, CandleQuery>((ref, query) {
  final window = candleWindow(query.interval, DateTime.now());
  return _guard(
    ref,
    (token) => ref.read(chartRepositoryProvider).fetchCandles(
          token: token,
          instrumentId: query.instrumentId,
          interval: query.interval,
          from: window.from,
          to: window.to,
        ),
  );
});

/// The Day's Targets ladder of one instrument, or `null` when the server has no
/// previous trading day for it.
final dayTargetsProvider =
    FutureProvider.autoDispose.family<DayTargets?, int>((ref, id) {
  return _guard(
    ref,
    (token) => ref
        .read(chartRepositoryProvider)
        .fetchDayTargets(token: token, instrumentId: id),
  );
});

/// The lot size of one instrument (units per lot), read once and remembered.
///
/// WHY: a position row carries contracts only — never `lot_size` — so a futures
/// row asks the instrument detail for it, to show "2 lots (150)" instead of a
/// bare "150". Unlike [instrumentDetailProvider] it does not refresh itself: a
/// lot size does not change. Any failure answers 1, so the row falls back to
/// showing the plain contract count.
final instrumentLotSizeProvider =
    FutureProvider.family<int, int>((ref, id) async {
  try {
    final detail = await _guard(
      ref,
      (token) => ref
          .read(chartRepositoryProvider)
          .fetchInstrumentDetail(token: token, instrumentId: id),
    );
    return detail.lotSize < 1 ? 1 : detail.lotSize;
  } catch (_) {
    return 1;
  }
});
