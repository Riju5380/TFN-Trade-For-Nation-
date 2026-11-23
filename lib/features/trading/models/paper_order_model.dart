import 'money_parsing.dart';

/// Which way an order goes. [apiValue] is exactly what the backend expects in
/// the `side` field.
enum OrderSide {
  /// Buy (opens/extends a long, or closes a short).
  buy('buy'),

  /// Sell (closes a long, or opens/extends a short).
  sell('sell');

  /// The string sent to and received from the API.
  final String apiValue;

  const OrderSide(this.apiValue);

  /// Reads the API's `side` string; anything unexpected counts as [buy].
  static OrderSide fromApi(Object? value) =>
      value == 'sell' ? OrderSide.sell : OrderSide.buy;
}

/// Market or limit. SL, SL-M and GTT arrive in a later backend phase
/// (PHASE_2 §6.3), so only these two exist.
enum OrderType {
  /// Fills straight away at the live price.
  market('market'),

  /// Waits until the price reaches the limit price.
  limit('limit');

  /// The string sent to and received from the API.
  final String apiValue;

  const OrderType(this.apiValue);

  /// Reads the API's `order_type` string; anything unexpected counts as
  /// [market].
  static OrderType fromApi(Object? value) =>
      value == 'limit' ? OrderType.limit : OrderType.market;
}

/// One order, exactly as the backend's shared `order` object
/// (docs/paper-trading/PHASE_2 §9). Used by the order result, the order book,
/// square-off responses and the realtime `order.updated` event.
///
/// Prices and money are for display only — the server decides fills.
class PaperOrder {
  /// Server id, used to cancel and to replace the row on `order.updated`.
  final int id;

  /// The traded instrument's id.
  final int instrumentId;

  /// Ticker text, e.g. `RELIANCE`.
  final String symbol;

  /// `equity`, `futures`, `options` or `commodity`.
  final String segment;

  /// Buy or sell.
  final OrderSide side;

  /// Market or limit.
  final OrderType orderType;

  /// Quantity in shares (equity) — lots arrive with futures/options.
  final int quantity;

  /// The limit price exactly as the server sent it (a string), or `null` for
  /// a market order.
  final String? limitPrice;

  /// `pending`, `executed`, `cancelled`, `rejected` or `expired`. Kept as the
  /// raw string so a status added later does not crash the app.
  final String status;

  /// Fill price, only when [status] is `executed`.
  final double? executedPrice;

  /// When the order filled, local time.
  final DateTime? executedAt;

  /// Money held for this order; non-zero only while pending.
  final double blockedAmount;

  /// Machine reason, only when [status] is `rejected`.
  final String? rejectionReason;

  /// `user` for the user's own orders; `quarter_end`, `auto_square_off`,
  /// `expiry` or `ipo_allotment` for system ones.
  final String source;

  /// When the order was created, local time.
  final DateTime? createdAt;

  /// Constructs a [PaperOrder].
  const PaperOrder({
    required this.id,
    required this.instrumentId,
    required this.symbol,
    required this.segment,
    required this.side,
    required this.orderType,
    required this.quantity,
    required this.status,
    required this.source,
    this.limitPrice,
    this.executedPrice,
    this.executedAt,
    this.blockedAmount = 0,
    this.rejectionReason,
    this.createdAt,
  });

  /// Builds an order from the API's `order` object.
  factory PaperOrder.fromJson(Map<String, dynamic> json) {
    return PaperOrder(
      id: json['id'] as int,
      instrumentId: json['instrument_id'] as int? ?? 0,
      symbol: json['symbol'] as String? ?? '',
      segment: json['segment'] as String? ?? '',
      side: OrderSide.fromApi(json['side']),
      orderType: OrderType.fromApi(json['order_type']),
      quantity: (json['quantity'] as num?)?.toInt() ?? 0,
      limitPrice: json['limit_price'] as String?,
      status: json['status'] as String? ?? '',
      executedPrice: parseMoney(json['executed_price']),
      executedAt: parseTimestamp(json['executed_at']),
      blockedAmount: parseMoney(json['blocked_amount']) ?? 0,
      rejectionReason: json['rejection_reason'] as String?,
      source: json['source'] as String? ?? 'user',
      createdAt: parseTimestamp(json['created_at']),
    );
  }

  /// Waiting for the price to reach the limit.
  bool get isPending => status == 'pending';

  /// Filled.
  bool get isExecuted => status == 'executed';

  /// True for orders the system placed (not the user): the order book shows a
  /// badge for these.
  bool get isSystem => source != 'user';
}
