/// The user's Paper Trading wallet, as returned by
/// `GET /paper-trading/wallet` (docs/paper-trading/PHASE_1_Foundation.md §9).
///
/// Phase 1 only has four keys. Phase 2 adds `blocked_balance`,
/// `available_balance` etc.; unknown keys are ignored on purpose (the API is
/// additive — README rule 10), so this model keeps working when they arrive.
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

  /// Constructs a [PaperWallet].
  const PaperWallet({
    required this.balance,
    required this.isActive,
    this.quarterStart,
    this.quarterEnd,
  });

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
