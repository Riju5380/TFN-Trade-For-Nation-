import 'money_parsing.dart';

/// One row of the cash ledger, from `GET /paper-trading/wallet/transactions`
/// (docs/paper-trading/PHASE_2 §9). Cash only: money blocked for limit orders
/// or margin never appears here.
class WalletTransaction {
  /// `credit` or `debit`. [amount] is always positive; this gives the sign.
  final String type;

  /// Always-positive amount.
  final double amount;

  /// Cash balance right after this row.
  final double balanceAfter;

  /// What caused it: `subscription_payment` (a quarter credit, paid or
  /// admin-granted), `paper_trade`, `quarter_reset`, …
  final String referenceType;

  /// Id of the related record, if any.
  final int? referenceId;

  /// When it happened, local time.
  final DateTime? createdAt;

  /// Constructs a [WalletTransaction].
  const WalletTransaction({
    required this.type,
    required this.amount,
    required this.balanceAfter,
    required this.referenceType,
    this.referenceId,
    this.createdAt,
  });

  /// Builds a row from the API object (rows have no `id`).
  factory WalletTransaction.fromJson(Map<String, dynamic> json) {
    return WalletTransaction(
      type: json['type'] as String? ?? 'credit',
      amount: parseMoney(json['amount']) ?? 0,
      balanceAfter: parseMoney(json['balance_after']) ?? 0,
      referenceType: json['reference_type'] as String? ?? '',
      referenceId: json['reference_id'] as int?,
      createdAt: parseTimestamp(json['created_at']),
    );
  }

  /// True for money coming in (green, "+").
  bool get isCredit => type == 'credit';

  /// Human label. Paid and admin-granted quarters look identical on the
  /// server, so both read "Quarter credit" (PHASE_2 §9).
  String get label {
    switch (referenceType) {
      case 'subscription_payment':
        return 'Quarter credit';
      case 'paper_trade':
        return 'Trade';
      case 'quarter_reset':
        return 'Quarter reset';
      default:
        return 'Adjustment';
    }
  }
}
