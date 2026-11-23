import 'dart:math' as math;

import '../models/candle_model.dart';
import '../models/indicator_settings_model.dart';

/// Technical-indicator maths for the chart. Pure functions: numbers in, numbers
/// out, no widgets and no network — so each formula is easy to read and to
/// check against a hand calculation.
///
/// A [Series] has one entry per candle. An indicator needs some history before
/// it can produce a value (a 20-candle average has nothing for the first 19
/// candles), so those early entries are `null` and are simply not drawn.
typedef Series = List<double?>;

/// Simple moving average: the plain average of the last [period] values.
Series sma(List<double> values, int period) {
  final result = List<double?>.filled(values.length, null);
  if (period <= 0 || values.length < period) return result;
  var windowSum = 0.0;
  for (var i = 0; i < values.length; i++) {
    windowSum += values[i];
    if (i >= period) windowSum -= values[i - period]; // slide the window
    if (i >= period - 1) result[i] = windowSum / period;
  }
  return result;
}

/// Exponential moving average: like [sma] but recent values weigh more.
///
/// It starts from the simple average of the first [period] values and then, for
/// each new value, `ema = value·k + previous·(1 − k)` with `k = 2 / (period+1)`.
Series ema(List<double> values, int period) {
  final result = List<double?>.filled(values.length, null);
  if (period <= 0 || values.length < period) return result;
  final k = 2 / (period + 1);
  var previous = values.sublist(0, period).reduce((a, b) => a + b) / period;
  result[period - 1] = previous;
  for (var i = period; i < values.length; i++) {
    previous = values[i] * k + previous * (1 - k);
    result[i] = previous;
  }
  return result;
}

/// The EMA of a series that begins with `null`s (like the MACD line), starting
/// at its first real value. The leading `null`s stay `null`.
Series _emaOfSeries(Series series, int period) {
  final first = series.indexWhere((v) => v != null);
  if (first < 0) return List<double?>.filled(series.length, null);
  final dense = [for (var i = first; i < series.length; i++) series[i]!];
  final smoothed = ema(dense, period);
  return [
    ...List<double?>.filled(first, null),
    ...smoothed,
  ];
}

/// Bollinger Bands: a [period]-value average (the middle band) with an upper and
/// lower band [deviations] standard deviations away. The bands widen when the
/// price is volatile and narrow when it is calm.
({Series mid, Series upper, Series lower}) bollinger(
  List<double> values, {
  int period = 20,
  double deviations = 2,
}) {
  final mid = sma(values, period);
  final upper = List<double?>.filled(values.length, null);
  final lower = List<double?>.filled(values.length, null);
  for (var i = period - 1; i < values.length && period > 0; i++) {
    final average = mid[i];
    if (average == null) continue;
    var squares = 0.0;
    for (var j = i - period + 1; j <= i; j++) {
      squares += math.pow(values[j] - average, 2).toDouble();
    }
    final deviation = math.sqrt(squares / period); // population std deviation
    upper[i] = average + deviations * deviation;
    lower[i] = average - deviations * deviation;
  }
  return (mid: mid, upper: upper, lower: lower);
}

/// Relative Strength Index (Wilder's method), 0–100. Above ~70 is often read as
/// "overbought", below ~30 as "oversold".
///
/// The first value uses the plain average gain and loss of the first [period]
/// changes; every later one smooths with Wilder's rule
/// `avg = (previous·(period−1) + now) / period`. A period with no movement at
/// all gives 50 (neither up nor down).
Series rsi(List<double> values, {int period = 14}) {
  final result = List<double?>.filled(values.length, null);
  if (period <= 0 || values.length <= period) return result;

  double toRsi(double gain, double loss) {
    if (loss == 0) return gain == 0 ? 50 : 100;
    return 100 - 100 / (1 + gain / loss);
  }

  var gainSum = 0.0;
  var lossSum = 0.0;
  for (var i = 1; i <= period; i++) {
    final change = values[i] - values[i - 1];
    if (change >= 0) {
      gainSum += change;
    } else {
      lossSum -= change;
    }
  }
  var avgGain = gainSum / period;
  var avgLoss = lossSum / period;
  result[period] = toRsi(avgGain, avgLoss);

  for (var i = period + 1; i < values.length; i++) {
    final change = values[i] - values[i - 1];
    final gain = change > 0 ? change : 0.0;
    final loss = change < 0 ? -change : 0.0;
    avgGain = (avgGain * (period - 1) + gain) / period;
    avgLoss = (avgLoss * (period - 1) + loss) / period;
    result[i] = toRsi(avgGain, avgLoss);
  }
  return result;
}

/// MACD (moving average convergence divergence): the gap between a fast and a
/// slow EMA (`macd`), a smoothed copy of that gap (`signal`), and the
/// difference between the two (`histogram`). A rising histogram means upward
/// momentum is building.
({Series macd, Series signal, Series histogram}) macd(
  List<double> values, {
  int fast = 12,
  int slow = 26,
  int signalPeriod = 9,
}) {
  final fastEma = ema(values, fast);
  final slowEma = ema(values, slow);
  final line = <double?>[
    for (var i = 0; i < values.length; i++)
      (fastEma[i] != null && slowEma[i] != null)
          ? fastEma[i]! - slowEma[i]!
          : null,
  ];
  final signal = _emaOfSeries(line, signalPeriod);
  final histogram = <double?>[
    for (var i = 0; i < values.length; i++)
      (line[i] != null && signal[i] != null) ? line[i]! - signal[i]! : null,
  ];
  return (macd: line, signal: signal, histogram: histogram);
}

/// Every indicator the user switched on, computed from the candles' closes.
///
/// Computed over the WHOLE loaded history, not just the part on screen: an
/// average needs the candles before the visible window to be right at its left
/// edge. A switched-off indicator is left `null` and costs nothing.
class ChartIndicators {
  /// The 20-candle simple moving average, or `null` when off.
  final Series? sma20;

  /// The 20-candle exponential moving average, or `null` when off.
  final Series? ema20;

  /// Bollinger middle, upper and lower bands, or `null` when off.
  final Series? bollingerMid, bollingerUpper, bollingerLower;

  /// RSI(14), or `null` when off.
  final Series? rsi14;

  /// MACD line, signal and histogram, or `null` when off.
  final Series? macdLine, macdSignal, macdHistogram;

  /// Constructs [ChartIndicators] (used by [computeIndicators]).
  const ChartIndicators({
    this.sma20,
    this.ema20,
    this.bollingerMid,
    this.bollingerUpper,
    this.bollingerLower,
    this.rsi14,
    this.macdLine,
    this.macdSignal,
    this.macdHistogram,
  });

  /// No indicators at all.
  static const ChartIndicators none = ChartIndicators();
}

/// Computes the indicators in [settings] for [candles] (oldest first).
ChartIndicators computeIndicators(
  List<Candle> candles,
  IndicatorSettings settings,
) {
  if (candles.isEmpty || settings.isEmpty) return ChartIndicators.none;
  final closes = [for (final c in candles) c.close];
  final bands = settings.bollinger ? bollinger(closes) : null;
  final macdResult = settings.macd ? macd(closes) : null;
  return ChartIndicators(
    sma20: settings.sma ? sma(closes, 20) : null,
    ema20: settings.ema ? ema(closes, 20) : null,
    bollingerMid: bands?.mid,
    bollingerUpper: bands?.upper,
    bollingerLower: bands?.lower,
    rsi14: settings.rsi ? rsi(closes) : null,
    macdLine: macdResult?.macd,
    macdSignal: macdResult?.signal,
    macdHistogram: macdResult?.histogram,
  );
}

/// The slice of [series] that lines up with a visible window of candles.
///
/// [visibleCount] entries ending [offsetFromRight] entries before the newest —
/// the same cut as `visibleSlice` makes for the candles — so each value sits
/// under its own candle.
Series sliceSeries(
  Series series,
  int visibleCount,
  int offsetFromRight,
) {
  if (series.isEmpty) return const [];
  final maxOffset = math.max(0, series.length - visibleCount);
  final offset = offsetFromRight.clamp(0, maxOffset);
  final end = series.length - offset;
  final start = math.max(0, end - visibleCount);
  return series.sublist(start, end);
}
