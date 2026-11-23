import 'money_parsing.dart';

/// One open position (or holding), the backend's `position` row
/// (docs/paper-trading/PHASE_2 §9). Also arrives inside `order.updated`.
///
/// P&L figures come from the server and are never recomputed on the device
/// (PHASE_2 §6.6). When the price feed is stale the server sends `null` for
/// [ltp], [unrealizedPnl] and [dayChangePercent] — the screen shows "—".
class PaperPosition {
  /// Server id, used for square-off.
  final int id;

  /// The instrument's id.
  final int instrumentId;

  /// Ticker text.
  final String symbol;

  /// `equity`, `futures`, `options` or `commodity`.
  final String segment;

  /// `long` or `short`.
  final String side;

  /// Signed size: negative for a short. Show the absolute value plus a
  /// Long/Short tag.
  final int netQuantity;

  /// Average entry price.
  final double averagePrice;

  /// Last traded price, or `null` when [isStale].
  final double? ltp;

  /// Margin held for a short, else 0.
  final double marginBlocked;

  /// Open profit/loss, or `null` when [isStale].
  final double? unrealizedPnl;

  /// Profit/loss already locked in on this open position.
  final double realizedPnl;

  /// Today's % move, or `null` when [isStale].
  final double? dayChangePercent;

  /// True while live prices are paused for this row.
  final bool isStale;

  /// How close the ACCOUNT is to automatic square-off: `ok`, `warning` or
  /// `critical`. `null` on a row with no margin (a long share), and on every
  /// margin row while any margin position has no fresh price — so for a margin
  /// row `null` means "unknown", never "fine" (PHASE_3 §5). The same value on
  /// every margin row: it describes the whole account.
  final String? liquidationRisk;

  /// Constructs a [PaperPosition].
  const PaperPosition({
    required this.id,
    required this.instrumentId,
    required this.symbol,
    required this.segment,
    required this.side,
    required this.netQuantity,
    required this.averagePrice,
    this.ltp,
    this.marginBlocked = 0,
    this.unrealizedPnl,
    this.realizedPnl = 0,
    this.dayChangePercent,
    this.isStale = false,
    this.liquidationRisk,
  });

  /// Builds a position from the API's row object.
  factory PaperPosition.fromJson(Map<String, dynamic> json) {
    return PaperPosition(
      id: json['id'] as int,
      instrumentId: json['instrument_id'] as int? ?? 0,
      symbol: json['symbol'] as String? ?? '',
      segment: json['segment'] as String? ?? '',
      side: json['side'] as String? ?? 'long',
      netQuantity: (json['net_quantity'] as num?)?.toInt() ?? 0,
      averagePrice: parseMoney(json['average_price']) ?? 0,
      ltp: parseMoney(json['ltp']),
      marginBlocked: parseMoney(json['margin_blocked']) ?? 0,
      unrealizedPnl: parseMoney(json['unrealized_pnl']),
      realizedPnl: parseMoney(json['realized_pnl']) ?? 0,
      dayChangePercent: parseMoney(json['day_change_percent']),
      isStale: json['is_stale'] as bool? ?? false,
      liquidationRisk: json['liquidation_risk'] as String?,
    );
  }

  /// Absolute share count for display ("10", never "-10").
  int get quantity => netQuantity.abs();

  /// True when margin is held for this row (a future, or a short), so the
  /// risk badge applies to it.
  bool get isMargin => marginBlocked > 0;

  /// True for a short position.
  bool get isShort => side == 'short' || netQuantity < 0;

  /// Defensive check from the backend notes (API_INDEX §7 issue #2): an older
  /// server could send a flat row with `net_quantity == 0`; treat it as "no
  /// position".
  bool get isFlat => netQuantity == 0;
}

/// The `totals` block under `GET /positions`.
class PositionTotals {
  /// Sum of open profit/loss.
  final double unrealizedPnl;

  /// Sum of realised P&L on the **open** positions only (closed P&L lives in
  /// Trades, PHASE_2 §6.6).
  final double realizedPnl;

  /// Sum of margin held for shorts.
  final double marginBlocked;

  /// Constructs [PositionTotals].
  const PositionTotals({
    this.unrealizedPnl = 0,
    this.realizedPnl = 0,
    this.marginBlocked = 0,
  });

  /// Builds totals from the API's `totals` object.
  factory PositionTotals.fromJson(Map<String, dynamic> json) {
    return PositionTotals(
      unrealizedPnl: parseMoney(json['unrealized_pnl']) ?? 0,
      realizedPnl: parseMoney(json['realized_pnl']) ?? 0,
      marginBlocked: parseMoney(json['margin_blocked']) ?? 0,
    );
  }
}

/// What `GET /positions` returns: the open rows and their totals.
class PositionsResult {
  /// Open positions (flat rows already removed).
  final List<PaperPosition> positions;

  /// Totals across [positions].
  final PositionTotals totals;

  /// Constructs a [PositionsResult].
  const PositionsResult({required this.positions, required this.totals});

  /// Builds the result, dropping any flat (`net_quantity == 0`) rows.
  factory PositionsResult.fromJson(Map<String, dynamic> json) {
    final rows = (json['positions'] as List? ?? [])
        .map((row) => PaperPosition.fromJson(row as Map<String, dynamic>))
        .where((p) => !p.isFlat)
        .toList();
    final totals = json['totals'];
    return PositionsResult(
      positions: rows,
      totals: totals is Map<String, dynamic>
          ? PositionTotals.fromJson(totals)
          : const PositionTotals(),
    );
  }
}
