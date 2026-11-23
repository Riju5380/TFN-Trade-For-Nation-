import 'dart:math' as math;

import 'live_price_model.dart';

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

  /// The server's instrument id, needed to place an order. `null` for the
  /// mock futures/options/commodity data, which has no server record yet —
  /// such an instrument can never be traded.
  final int? id;

  /// Smallest price step, as the server sent it (a string such as `"0.05"`).
  /// `null` for mock data.
  final String? tickSize;

  /// Shares (or units) per lot; 1 for equity.
  final int lotSize;

  /// False when the server says this instrument cannot be traded (indices
  /// are listed for display only).
  final bool isTradable;

  /// True when the live price is stale (feed paused) or missing, so the
  /// screen shows "—" and Buy/Sell must stay disabled.
  final bool isStale;

  /// True for an index such as NIFTY 50: shown, never traded.
  final bool isIndex;

  /// Expiry date (`YYYY-MM-DD`) of a futures/options contract, else `null`.
  final String? expiryDate;

  /// The underlying's ticker for a contract (e.g. `NIFTY`), else `null`.
  final String? underlying;

  /// Open interest (contracts outstanding) for a contract, else `null`.
  final int? openInterest;

  /// Constructs an [Instrument] instance. The live-only fields default to the
  /// values mock data needs, so the existing `const` mock lists still compile.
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
    this.id,
    this.tickSize,
    this.lotSize = 1,
    this.isTradable = true,
    this.isStale = false,
    this.isIndex = false,
    this.expiryDate,
    this.underlying,
    this.openInterest,
  });

  /// Builds an instrument from one row of `GET /paper-trading/instruments`
  /// (docs/paper-trading/PHASE_1 §9).
  ///
  /// The server sends prices as strings and the whole `price` block as `null`
  /// when no tick has arrived; in that case the prices become 0 and
  /// [isStale] is set so the UI shows "—" instead of a fake price.
  factory Instrument.fromApi(Map<String, dynamic> json) {
    double number(Object? value) =>
        value is num ? value.toDouble() : double.tryParse('$value') ?? 0;

    final price = json['price'];
    final hasPrice = price is Map<String, dynamic> && price['ltp'] != null;
    final p = hasPrice ? price : const <String, dynamic>{};
    return Instrument(
      id: json['id'] as int?,
      symbol: json['symbol'] as String? ?? '',
      name: json['name'] as String? ?? '',
      price: number(p['ltp']),
      changeAmount: number(p['change']),
      changePercent: number(p['change_percent']),
      high: number(p['high']),
      low: number(p['low']),
      prevClose: number(p['prev_close']),
      segment: MarketSegment.values.firstWhere(
        (s) => s.name == json['segment'],
        orElse: () => MarketSegment.equity,
      ),
      tickSize: json['tick_size'] as String?,
      lotSize: (json['lot_size'] as num?)?.toInt() ?? 1,
      isTradable: json['is_tradable'] as bool? ?? true,
      isStale: !hasPrice || (p['is_stale'] as bool? ?? false),
      isIndex: json['instrument_type'] == 'INDEX',
      expiryDate: json['expiry_date'] as String?,
      underlying: json['underlying'] as String?,
      openInterest: (p['oi'] as num?)?.toInt(),
    );
  }

  /// Returns true if the daily price change is positive or zero.
  bool get isPositive => changeAmount >= 0;

  /// This instrument with the live tick [live] laid over its price, or `this`
  /// when there is no tick.
  ///
  /// The socket only carries last price and change, so the day's high and low
  /// are widened when the new price goes beyond them (a new price outside the
  /// range IS a new extreme), and everything else stays as loaded. A tick also
  /// proves the price is current, so [isStale] becomes false.
  Instrument withLive(LivePrice? live) {
    if (live == null) return this;
    return Instrument(
      id: id,
      symbol: symbol,
      name: name,
      price: live.ltp,
      changeAmount: live.change ?? changeAmount,
      changePercent: live.changePercent ?? changePercent,
      // A share loaded with no price has high/low of 0: start both at the tick.
      high: high > 0 ? math.max(high, live.ltp) : live.ltp,
      low: low > 0 ? math.min(low, live.ltp) : live.ltp,
      prevClose: prevClose,
      segment: segment,
      tickSize: tickSize,
      lotSize: lotSize,
      isTradable: isTradable,
      isStale: false,
      isIndex: isIndex,
      expiryDate: expiryDate,
      underlying: underlying,
      openInterest: openInterest,
    );
  }
}
