import 'money_parsing.dart';

/// The small `wallet` block that comes back with every order, cancel and
/// square-off response, and inside every `order.updated` realtime event
/// (docs/paper-trading/PHASE_2 §9, "Wallet block").
///
/// WHY it exists: after each trade the Market header must show the new
/// spendable money immediately, without waiting for another `GET /wallet`.
class WalletBalances {
  /// Cash in the wallet, including money held for pending orders.
  final double balance;

  /// Money held for pending limit orders and short-sale margin.
  final double blockedBalance;

  /// **The** spendable figure. Always use this, never [balance], for
  /// "can I afford it" (PHASE_2 §7).
  final double availableBalance;

  /// Constructs a [WalletBalances].
  const WalletBalances({
    required this.balance,
    required this.blockedBalance,
    required this.availableBalance,
  });

  /// Builds the block from its JSON object; missing keys become 0.
  factory WalletBalances.fromJson(Map<String, dynamic> json) {
    return WalletBalances(
      balance: parseMoney(json['balance']) ?? 0,
      blockedBalance: parseMoney(json['blocked_balance']) ?? 0,
      availableBalance: parseMoney(json['available_balance']) ?? 0,
    );
  }
}
