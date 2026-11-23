import 'money_parsing.dart';

/// The answer to `POST /paper-trading/orders/preview`: what an order would
/// cost, before the user confirms (docs/paper-trading/PHASE_2 §6.3 and §9).
///
/// The preview ALWAYS answers 200. A refusal is `ok == false` with a
/// [reason] only — no message and no extra fields — and the money figures are
/// `null` (shown as "—"). Nothing is written on the server.
class OrderPreview {
  /// The price the server would use (live price, or the limit price).
  final double? priceUsed;

  /// Price × quantity.
  final double? contractValue;

  /// Brokerage/charges.
  final double? charges;

  /// Cash this order needs.
  final double? cashRequired;

  /// Margin held if this sell opens a short.
  final double? marginRequired;

  /// Spendable money right now.
  final double? availableBalance;

  /// Spendable money if the order went through.
  final double? availableAfter;

  /// True when this sell goes beyond the shares held and opens a short.
  final bool willOpenShort;

  /// False when the server would refuse the order: disable Confirm.
  final bool ok;

  /// Machine reason when [ok] is false (`market_closed`, …); map it with
  /// `OrderRejection.messageForReason`.
  final String? reason;

  /// Constructs an [OrderPreview].
  const OrderPreview({
    required this.ok,
    this.priceUsed,
    this.contractValue,
    this.charges,
    this.cashRequired,
    this.marginRequired,
    this.availableBalance,
    this.availableAfter,
    this.willOpenShort = false,
    this.reason,
  });

  /// Builds a preview from the API response.
  factory OrderPreview.fromJson(Map<String, dynamic> json) {
    return OrderPreview(
      priceUsed: parseMoney(json['price_used']),
      contractValue: parseMoney(json['contract_value']),
      charges: parseMoney(json['charges']),
      cashRequired: parseMoney(json['cash_required']),
      marginRequired: parseMoney(json['margin_required']),
      availableBalance: parseMoney(json['available_balance']),
      availableAfter: parseMoney(json['available_after']),
      willOpenShort: json['will_open_short'] as bool? ?? false,
      ok: json['ok'] as bool? ?? false,
      reason: json['reason'] as String?,
    );
  }

  /// Money that stays held until a limit order fills or is cancelled
  /// ("₹X will be held…", PHASE_2 §6.3). Summing two server figures for a
  /// label is display only; the server does the real blocking.
  double get heldAmount => (cashRequired ?? 0) + (marginRequired ?? 0);
}
