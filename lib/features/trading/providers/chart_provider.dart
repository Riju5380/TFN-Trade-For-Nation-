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

/// The chart settings (which intervals exist) of one instrument. If the
/// settings cannot be loaded the standard three intervals are used, so the
/// chart still works.
final chartConfigProvider =
    FutureProvider.autoDispose.family<ChartConfig, int>((ref, id) async {
  try {
    return await _guard(
      ref,
      (token) => ref
          .read(chartRepositoryProvider)
          .fetchChartConfig(token: token, instrumentId: id),
    );
  } on ApiException catch (e) {
    if (e.statusCode == 401 || e.body['reason'] == 'segment_disabled') {
      rethrow;
    }
    return ChartConfig.standard;
  }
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
