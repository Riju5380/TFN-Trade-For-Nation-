import '../../trading/models/money_parsing.dart';
import '../../trading/models/wallet_balances_model.dart';

/// The user's Paper Trading wallet, as returned by
/// `GET /paper-trading/wallet` (docs/paper-trading/PHASE_1_Foundation.md §9
/// and PHASE_2 §9).
///
/// Phase 1 had four keys. Phase 2 adds five more (`blocked_balance`,
/// `available_balance`, `unrealized_pnl`, `account_value`, `margin_used`).
/// Unknown keys are ignored on purpose (the API is additive — README rule
/// 10), and the five new ones fall back to sensible values when an older
/// server omits them, so this model works against either.
class PaperWallet {
  /// Virtual balance in rupees.
  ///
  /// WHY `num`: the backend sends this one field as a JSON *number* that may
  /// have no decimal point (`100000`), unlike most money fields which are
  /// strings (README rule 1). `num` accepts both `int` and `double`.
  final num balance;

  /// Whether the subscription is currently active. `false` for users who
  /// never subscribed AND for users whose quarter has ended.
  final bool isActive;

  /// Start of the paid quarter, or `null` if there is no wallet row yet.
  final DateTime? quarterStart;

  /// End of the paid quarter, or `null` if there is no wallet row yet.
  final DateTime? quarterEnd;

  /// Money held for pending limit orders and short-sale margin, or `null`
  /// when the server did not send it (read through [blockedBalance]).
  final double? _blockedBalance;

  /// Spendable money, or `null` when not sent (read via [availableBalance]).
  final double? _availableBalance;

  /// Open-position profit/loss, or `null` when not sent.
  final double? _unrealizedPnl;

  /// Cash plus open positions' value, or `null` when not sent.
  final double? _accountValue;

  /// Margin currently used by short positions, or `null` when not sent.
  final double? _marginUsed;

  /// Account risk: `ok`, `warning` or `critical`; `null` when a margin
  /// position has no fresh price, and also when an older server omits the key
  /// (PHASE_3 §6.4: treat a missing key as `null`). Never read `null` as fine.
  final String? maintenanceStatus;

  /// Constructs a [PaperWallet]. The Phase 2 money fields are optional so
  /// Phase 1 style wallets (and old tests) still build.
  const PaperWallet({
    required this.balance,
    required this.isActive,
    this.quarterStart,
    this.quarterEnd,
    double? blockedBalance,
    double? availableBalance,
    double? unrealizedPnl,
    double? accountValue,
    double? marginUsed,
    this.maintenanceStatus,
  })  : _blockedBalance = blockedBalance,
        _availableBalance = availableBalance,
        _unrealizedPnl = unrealizedPnl,
        _accountValue = accountValue,
        _marginUsed = marginUsed;

  /// Money held for pending orders and margin (0 when unknown).
  double get blockedBalance => _blockedBalance ?? 0;

  /// **The** spendable figure shown in the Market header and used for "can I
  /// afford it". Falls back to [balance] only for an older server that does
  /// not send `available_balance`.
  double get availableBalance => _availableBalance ?? balance.toDouble();

  /// Profit/loss on open positions (0 when unknown).
  double get unrealizedPnl => _unrealizedPnl ?? 0;

  /// Total account value (falls back to [balance]).
  double get accountValue => _accountValue ?? balance.toDouble();

  /// Margin used by futures and short positions (0 when unknown).
  double get marginUsed => _marginUsed ?? 0;

  /// True when the cash balance is below zero (gap losses after an automatic
  /// square-off). The account may then only CLOSE positions (PHASE_3 §6.6).
  bool get isCashLocked => balance < 0;

  /// True when the account risk banner should show (`warning` or `critical`).
  bool get hasRiskWarning =>
      maintenanceStatus == 'warning' || maintenanceStatus == 'critical';

  /// Returns this wallet with its three cash figures replaced by [balances],
  /// the `wallet` block from an order response or `order.updated` event.
  ///
  /// WHY: lets the header update the instant a trade happens, without an
  /// extra `GET /wallet`. P&L and account value are left as they were — they
  /// refresh on the next full load.
  PaperWallet withBalances(WalletBalances balances) {
    return PaperWallet(
      balance: balances.balance,
      isActive: isActive,
      quarterStart: quarterStart,
      quarterEnd: quarterEnd,
      blockedBalance: balances.blockedBalance,
      availableBalance: balances.availableBalance,
      unrealizedPnl: _unrealizedPnl,
      accountValue: _accountValue,
      marginUsed: _marginUsed,
      maintenanceStatus: maintenanceStatus,
    );
  }

  /// A user who has never subscribed (the backend answers this shape when
  /// there is no wallet row: balance 0, inactive, null dates).
  static const PaperWallet none = PaperWallet(balance: 0, isActive: false);

  /// Builds a wallet from the inner `wallet` object of the API response.
  factory PaperWallet.fromJson(Map<String, dynamic> json) {
    return PaperWallet(
      balance: (json['balance'] as num?) ?? 0,
      isActive: json['is_active'] as bool? ?? false,
      quarterStart: _parseDate(json['quarter_start_date']),
      quarterEnd: _parseDate(json['quarter_end_date']),
      blockedBalance: parseMoney(json['blocked_balance']),
      availableBalance: parseMoney(json['available_balance']),
      unrealizedPnl: parseMoney(json['unrealized_pnl']),
      accountValue: parseMoney(json['account_value']),
      marginUsed: parseMoney(json['margin_used']),
      maintenanceStatus: json['maintenance_status'] as String?,
    );
  }

  /// True when the user had a quarter that has now ended — the gate shows
  /// "renew" instead of "subscribe" for these users.
  bool get isExpired {
    final end = quarterEnd;
    return !isActive && end != null && end.isBefore(DateTime.now());
  }

  /// Whole days left in the quarter (0 when expired or unknown), shown as
  /// "expires in N days".
  int get daysLeft {
    final end = quarterEnd;
    if (end == null) return 0;
    final left = end.difference(DateTime.now()).inDays;
    return left < 0 ? 0 : left;
  }

  /// Parses an ISO-8601 timestamp (`...Z` or `+00:00`) into local time, or
  /// returns `null` for a missing value. The server sends UTC; the app shows
  /// IST via the device clock (README rule 12).
  static DateTime? _parseDate(Object? value) {
    if (value is! String) return null;
    return DateTime.tryParse(value)?.toLocal();
  }
}
