import 'money_parsing.dart';

/// One executed trade (a fill), the backend's shared `trade` object
/// (docs/paper-trading/PHASE_2 §9).
///
/// Inside an order response only the first nine fields are present; the
/// `GET /trades` list adds instrument, side, source and time — those extra
/// fields are therefore nullable here.
class PaperTrade {
  /// Server id.
  final int id;

  /// Fill price.
  final double price;

  /// Shares traded.
  final int quantity;

  /// Price × quantity, computed by the server.
  final double contractValue;

  /// Brokerage/charges for this trade.
  final double charges;

  /// Signed change to the cash balance (negative for a buy).
  final double cashEffect;

  /// Profit/loss locked in by this trade. `null` for trades that only open or
  /// add to a position.
  final double? realizedPnl;

  /// `open`, `add`, `reduce`, `close` or `flip`.
  final String positionEffect;

  /// Position size after this trade (0 once closed).
  final int netQuantityAfter;

  /// Instrument id — only in the trades list.
  final int? instrumentId;

  /// Ticker text — only in the trades list.
  final String? symbol;

  /// Segment — only in the trades list.
  final String? segment;

  /// `buy` or `sell` — only in the trades list.
  final String? side;

  /// `user`, `quarter_end`, `auto_square_off`, `expiry` or `ipo_allotment`.
  final String source;

  /// When the trade happened (local time) — only in the trades list.
  final DateTime? executedAt;

  /// Constructs a [PaperTrade].
  const PaperTrade({
    required this.id,
    required this.price,
    required this.quantity,
    required this.contractValue,
    required this.charges,
    required this.cashEffect,
    required this.positionEffect,
    required this.netQuantityAfter,
    this.realizedPnl,
    this.instrumentId,
    this.symbol,
    this.segment,
    this.side,
    this.source = 'user',
    this.executedAt,
  });

  /// Builds a trade from the API's `trade` object (either shape).
  factory PaperTrade.fromJson(Map<String, dynamic> json) {
    return PaperTrade(
      id: json['id'] as int,
      price: parseMoney(json['price']) ?? 0,
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      contractValue: parseMoney(json['contract_value']) ?? 0,
      charges: parseMoney(json['charges']) ?? 0,
      cashEffect: parseMoney(json['cash_effect']) ?? 0,
      realizedPnl: parseMoney(json['realized_pnl']),
      positionEffect: json['position_effect'] as String? ?? '',
      netQuantityAfter: (json['net_quantity_after'] as num?)?.toInt() ?? 0,
      instrumentId: json['instrument_id'] as int?,
      symbol: json['symbol'] as String?,
      segment: json['segment'] as String?,
      side: json['side'] as String?,
      source: json['source'] as String? ?? 'user',
      executedAt: parseTimestamp(json['executed_at']),
    );
  }
}
