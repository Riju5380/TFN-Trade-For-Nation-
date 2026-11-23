/// Which technical indicators the user has switched on for the chart.
///
/// Indicators are drawn from the candles the app already has — nothing extra
/// is requested from the server. Their periods are the classic defaults
/// (SMA 20, EMA 20, Bollinger 20 ± 2, RSI 14, MACD 12/26/9) and are not
/// adjustable yet.
///
/// SMA, EMA and Bollinger Bands are **overlays** drawn on the price. RSI and
/// MACD each get their own **panel** under the volume bars.
class IndicatorSettings {
  /// Simple moving average over 20 candles (overlay).
  final bool sma;

  /// Exponential moving average over 20 candles (overlay).
  final bool ema;

  /// Bollinger Bands: a 20-candle average with bands two standard deviations
  /// either side (overlay).
  final bool bollinger;

  /// Relative Strength Index over 14 candles, 0–100 (panel).
  final bool rsi;

  /// MACD (12, 26, 9): the line, its signal line and the histogram (panel).
  final bool macd;

  /// Constructs [IndicatorSettings]; everything is off by default.
  const IndicatorSettings({
    this.sma = false,
    this.ema = false,
    this.bollinger = false,
    this.rsi = false,
    this.macd = false,
  });

  /// Returns a copy with the given switches changed.
  IndicatorSettings copyWith({
    bool? sma,
    bool? ema,
    bool? bollinger,
    bool? rsi,
    bool? macd,
  }) {
    return IndicatorSettings(
      sma: sma ?? this.sma,
      ema: ema ?? this.ema,
      bollinger: bollinger ?? this.bollinger,
      rsi: rsi ?? this.rsi,
      macd: macd ?? this.macd,
    );
  }

  /// True when no indicator is on.
  bool get isEmpty => !sma && !ema && !bollinger && !rsi && !macd;

  /// How many indicator panels (RSI, MACD) sit under the volume bars. The
  /// chart grows taller by one panel height for each.
  int get panelCount => (rsi ? 1 : 0) + (macd ? 1 : 0);

  /// How many indicators are on (shown as a count on the Indicators button).
  int get activeCount =>
      [sma, ema, bollinger, rsi, macd].where((on) => on).length;

  @override
  bool operator ==(Object other) =>
      other is IndicatorSettings &&
      other.sma == sma &&
      other.ema == ema &&
      other.bollinger == bollinger &&
      other.rsi == rsi &&
      other.macd == macd;

  @override
  int get hashCode => Object.hash(sma, ema, bollinger, rsi, macd);
}
