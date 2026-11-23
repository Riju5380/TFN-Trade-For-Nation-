import 'paper_order_model.dart';
import 'paper_trade_model.dart';
import 'wallet_balances_model.dart';

/// The success answer of `POST /orders`, `POST /positions/{id}/square-off`
/// and `DELETE /orders/{id}`: the order, the trade it caused (if any) and the
/// new wallet figures (docs/paper-trading/PHASE_2 §9).
class OrderResult {
  /// The order after the action.
  final PaperOrder order;

  /// The fill, or `null` for a pending limit order or a cancel.
  final PaperTrade? trade;

  /// Fresh cash figures — push them into the header straight away.
  final WalletBalances wallet;

  /// Constructs an [OrderResult].
  const OrderResult({required this.order, required this.wallet, this.trade});

  /// Builds a result from the API response.
  factory OrderResult.fromJson(Map<String, dynamic> json) {
    final trade = json['trade'];
    return OrderResult(
      order: PaperOrder.fromJson(json['order'] as Map<String, dynamic>),
      trade: trade is Map<String, dynamic> ? PaperTrade.fromJson(trade) : null,
      wallet: WalletBalances.fromJson(json['wallet'] as Map<String, dynamic>),
    );
  }
}

/// One line of the `POST /positions/square-off-all` answer: either the closing
/// order, or why that position could not be closed.
class SquareOffItem {
  /// The position this line is about.
  final int positionId;

  /// True when the position was closed.
  final bool ok;

  /// The closing order when [ok] (square-off-all items carry no trade).
  final PaperOrder? order;

  /// Machine reason when not [ok].
  final String? reason;

  /// Server message to show when not [ok].
  final String? message;

  /// Constructs a [SquareOffItem].
  const SquareOffItem({
    required this.positionId,
    required this.ok,
    this.order,
    this.reason,
    this.message,
  });

  /// Builds an item from the API's `results` entry.
  factory SquareOffItem.fromJson(Map<String, dynamic> json) {
    final order = json['order'];
    return SquareOffItem(
      positionId: json['position_id'] as int? ?? 0,
      ok: json['ok'] as bool? ?? false,
      order: order is Map<String, dynamic> ? PaperOrder.fromJson(order) : null,
      reason: json['reason'] as String?,
      message: json['message'] as String?,
    );
  }
}

/// The answer of `POST /positions/square-off-all`: one [SquareOffItem] per
/// position (always HTTP 200, even when some fail) plus the new wallet.
class SquareOffAllResult {
  /// One line per position that was attempted. Empty when nothing was open.
  final List<SquareOffItem> results;

  /// Fresh cash figures.
  final WalletBalances wallet;

  /// Constructs a [SquareOffAllResult].
  const SquareOffAllResult({required this.results, required this.wallet});

  /// Builds the result from the API response.
  factory SquareOffAllResult.fromJson(Map<String, dynamic> json) {
    return SquareOffAllResult(
      results: (json['results'] as List? ?? [])
          .map((r) => SquareOffItem.fromJson(r as Map<String, dynamic>))
          .toList(),
      wallet: WalletBalances.fromJson(json['wallet'] as Map<String, dynamic>),
    );
  }

  /// How many positions failed to close.
  int get failedCount => results.where((r) => !r.ok).length;
}

/// A live `order.updated` realtime event (PHASE_2 §4): the order that
/// changed, plus the trade, the resulting position and the wallet.
class OrderUpdate {
  /// The order that changed.
  final PaperOrder order;

  /// The fill, or `null` for placed/cancelled/expired/rejected events.
  final PaperTrade? trade;

  /// The position after the change, or `null` when none is open (a first
  /// pending limit order, or after a full close). A flat row
  /// (`net_quantity == 0`) from an older server is also turned into `null`.
  final Map<String, dynamic>? position;

  /// Fresh cash figures.
  final WalletBalances? wallet;

  /// Constructs an [OrderUpdate].
  const OrderUpdate({
    required this.order,
    this.trade,
    this.position,
    this.wallet,
  });

  /// Builds an event from the decoded JSON payload.
  factory OrderUpdate.fromJson(Map<String, dynamic> json) {
    // Realtime payloads may arrive with loosely typed nested maps, so copy
    // each one into a Map<String, dynamic> before reading it.
    Map<String, dynamic>? asMap(Object? value) =>
        value is Map ? Map<String, dynamic>.from(value) : null;

    final trade = asMap(json['trade']);
    final wallet = asMap(json['wallet']);
    final position = asMap(json['position']);
    final hasPosition = position != null &&
        ((position['net_quantity'] as num?)?.toInt() ?? 0) != 0;
    return OrderUpdate(
      order: PaperOrder.fromJson(asMap(json['order'])!),
      trade: trade == null ? null : PaperTrade.fromJson(trade),
      position: hasPosition ? position : null,
      wallet: wallet == null ? null : WalletBalances.fromJson(wallet),
    );
  }
}
