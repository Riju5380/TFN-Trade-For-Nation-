/// Enumeration of all supported trading market segments in TFN.
///
/// Equity and Forex were removed from scope by the client (see
/// REQUIREMENTS.md section 2's removal note) — only these 3 remain.
enum MarketSegment {
  /// Cash equity (shares). Back in scope since 2026-11-21.
  equity,

  /// Futures contract trading.
  futures,

  /// Options contract trading.
  options,

  /// Commodity trading (e.g. Gold, Crude Oil).
  commodity,
}

/// Unified data model representing a tradable financial instrument.
///
/// Shared across all market segments (Futures, Options, Commodity).
/// Holds real-time price indicators and daily price movement data.
class Instrument {
  /// Instrument ticker or trading pair symbol (e.g. "USD/INR", "RELIANCE").
  final String symbol;

  /// Full descriptive name of the instrument (e.g. "US Dollar / Indian Rupee").
  final String name;

  /// Current last traded market price (LTP).
  final double price;

  /// Daily price change amount compared to previous session close.
  final double changeAmount;

  /// Daily price change percentage compared to previous session close.
  final double changePercent;

  /// High price reached during the current session.
  final double high;

  /// Low price reached during the current session.
  final double low;

  /// Previous session closing price.
  final double prevClose;

  /// Market segment classification for this instrument.
  final MarketSegment segment;

  /// Constructs an [Instrument] instance.
  const Instrument({
    required this.symbol,
    required this.name,
    required this.price,
    required this.changeAmount,
    required this.changePercent,
    required this.high,
    required this.low,
    required this.prevClose,
    required this.segment,
  });

  /// Returns true if the daily price change is positive or zero.
  bool get isPositive => changeAmount >= 0;
}
