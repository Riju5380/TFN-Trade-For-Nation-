import 'money_parsing.dart';
import 'paper_trade_model.dart';

/// A notice that the SYSTEM closed one of the user's positions: the account's
/// losses reached the margin limit (`auto_square_off`) or the contract expired
/// and was settled (`expiry`) — docs/paper-trading/PHASE_3 §6.5.
///
/// It comes from two places that must look the same to the user: the realtime
/// `position.closed` event (live), and the trades list (`source=
/// auto_square_off|expiry`) checked when the app opens, for a user who was
/// offline when it happened.
class PositionClosedNotice {
  /// `auto_square_off` or `expiry`.
  final String reason;

  /// The instrument that was closed.
  final int instrumentId;

  /// Ticker text.
  final String symbol;

  /// Contracts closed (never negative).
  final int quantity;

  /// The price it was closed at.
  final double? price;

  /// Profit/loss locked in by the close (0 when none).
  final double realizedPnl;

  /// The closing trade's id; the app remembers the highest one it has shown.
  final int tradeId;

  /// The sentence to show the user.
  final String message;

  /// Constructs a [PositionClosedNotice].
  const PositionClosedNotice({
    required this.reason,
    required this.instrumentId,
    required this.symbol,
    required this.quantity,
    required this.tradeId,
    required this.message,
    this.price,
    this.realizedPnl = 0,
  });

  /// Builds a notice from the `position.closed` event payload.
  factory PositionClosedNotice.fromJson(Map<String, dynamic> json) {
    final reason = json['reason'] as String? ?? '';
    return PositionClosedNotice(
      reason: reason,
      instrumentId: json['instrument_id'] as int? ?? 0,
      symbol: json['symbol'] as String? ?? '',
      quantity: ((json['quantity'] as num?)?.toInt() ?? 0).abs(),
      price: parseMoney(json['price']),
      realizedPnl: parseMoney(json['realized_pnl']) ?? 0,
      tradeId: json['trade_id'] as int? ?? 0,
      message: json['message'] as String? ?? defaultMessage(reason),
    );
  }

  /// Builds a notice from a trade found in the trades list (the offline
  /// route). The list has no sentence, so [defaultMessage] supplies one.
  factory PositionClosedNotice.fromTrade(PaperTrade trade) {
    return PositionClosedNotice(
      reason: trade.source,
      instrumentId: trade.instrumentId ?? 0,
      symbol: trade.symbol ?? '',
      quantity: trade.quantity.abs(),
      price: trade.price,
      realizedPnl: trade.realizedPnl ?? 0,
      tradeId: trade.id,
      message: defaultMessage(trade.source),
    );
  }

  /// The sentence used when the server sent none.
  static String defaultMessage(String reason) => reason == 'expiry'
      ? 'Position closed: the contract expired and was settled at the last '
          'price.'
      : 'Position closed: margin threshold reached.';

  /// A short heading for the banner.
  String get title =>
      reason == 'expiry' ? 'Contract expired' : 'Position squared off';
}
