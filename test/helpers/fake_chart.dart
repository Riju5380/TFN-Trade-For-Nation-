/// A test double for the chart API (settings, candles, Day's Targets) - no
/// real network is touched.
library;

import 'package:tfn/features/trading/models/candle_model.dart';
import 'package:tfn/features/trading/repository/chart_repository.dart';
import 'package:tfn/features/trading/utils/chart_series.dart';

/// [count] candles for [interval] whose LAST candle is the bucket that is
/// running right now (it started a minute ago), so the live price can move it.
///
/// Closes rise by 1 per candle (100, 101, 102, …) so a test can tell candles
/// apart; volume is 1,000 + 10 per candle.
List<Candle> runningCandles(String interval, {int count = 30}) {
  final seconds = intervalSeconds(interval);
  final now = DateTime.now();
  final lastStart = now.subtract(const Duration(minutes: 1));
  return [
    for (var i = 0; i < count; i++)
      Candle(
        time: lastStart.subtract(Duration(seconds: seconds * (count - 1 - i))),
        open: 100.0 + i - 0.5,
        high: 100.0 + i + 1,
        low: 100.0 + i - 1,
        close: 100.0 + i,
        volume: 1000.0 + i * 10,
      ),
  ];
}

/// A Day's Targets ladder like the server's (based on 20 Nov).
const DayTargets testDayTargets = DayTargets(
  basedOn: '2026-11-20',
  pivot: 2700,
  r1: 2730,
  r2: 2760,
  r3: 2780,
  s1: 2680,
  s2: 2650,
  s3: 2630,
);

/// In-memory [ChartRepository]. By default every interval answers with
/// [runningCandles]; set [candles] to fix the answer, `*Error` to make a call
/// throw, and read [intervalsAsked] / [lastWindow] to see what was requested.
class FakeChartRepository implements ChartRepository {
  /// The chart settings [fetchInstrumentDetail] answers with.
  ChartConfig config;

  /// When set, returned for every interval; otherwise [runningCandles] is
  /// generated for the asked interval.
  List<Candle>? candles;

  /// What [fetchDayTargets] answers (`null` = "no previous trading day").
  DayTargets? targets;

  /// Set to make the matching call throw.
  Object? candlesError;
  Object? targetsError;

  /// Every interval [fetchCandles] was asked for, in order.
  final List<String> intervalsAsked = [];

  /// The `from`/`to` of the last [fetchCandles] call.
  DateTime? lastFrom;
  DateTime? lastTo;

  /// What [fetchInstrumentDetail] answers for bid and ask (`null` = none, like
  /// an index with no order book).
  double? bid;
  double? ask;

  /// Set to make [fetchInstrumentDetail] throw.
  Object? detailError;

  /// The lot size [fetchInstrumentDetail] answers with (1 = a share).
  int lotSize = 1;

  /// How many times the detail was requested (the page re-reads it).
  int detailCalls = 0;

  /// Constructs the fake. Bid and ask default to 129.90 / 130.10.
  FakeChartRepository({
    this.config = ChartConfig.standard,
    this.candles,
    this.targets = testDayTargets,
    this.bid = 129.90,
    this.ask = 130.10,
  });

  @override
  Future<InstrumentDetail> fetchInstrumentDetail({
    required String token,
    required int instrumentId,
  }) async {
    detailCalls++;
    if (detailError != null) throw detailError!;
    return InstrumentDetail(
      chart: config,
      bid: bid,
      ask: ask,
      lotSize: lotSize,
    );
  }

  @override
  Future<List<Candle>> fetchCandles({
    required String token,
    required int instrumentId,
    required String interval,
    required DateTime from,
    required DateTime to,
  }) async {
    intervalsAsked.add(interval);
    lastFrom = from;
    lastTo = to;
    if (candlesError != null) throw candlesError!;
    return candles ?? runningCandles(interval);
  }

  @override
  Future<DayTargets?> fetchDayTargets({
    required String token,
    required int instrumentId,
  }) async {
    if (targetsError != null) throw targetsError!;
    return targets;
  }
}
