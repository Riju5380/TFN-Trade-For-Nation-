/// One underlying you can trade contracts on (NIFTY, RELIANCE…), from
/// `GET /paper-trading/underlyings?segment=futures` (docs/paper-trading
/// PHASE_3 §9).
///
/// WHY it exists: futures are browsed top-down — pick the underlying, pick an
/// expiry, then pick the contract — so the app needs the list of underlyings
/// and the expiry dates the server has contracts for.
class Underlying {
  /// Server id, used in the route (`/market/futures/:id`).
  final int id;

  /// Ticker text, e.g. `NIFTY`. Also the `underlying=` filter for contracts.
  final String name;

  /// `index` or `stock`.
  final String kind;

  /// The instrument id of the spot (cash) price, or `null` when the server has
  /// none. Not used for ordering.
  final int? spotInstrumentId;

  /// Future expiry dates, `YYYY-MM-DD`, earliest first (the server sorts).
  final List<String> futuresExpiries;

  /// Constructs an [Underlying].
  const Underlying({
    required this.id,
    required this.name,
    required this.kind,
    this.spotInstrumentId,
    this.futuresExpiries = const [],
  });

  /// Builds an underlying from one entry of the `underlyings` list.
  factory Underlying.fromJson(Map<String, dynamic> json) {
    final expiries = json['expiries'];
    final futures = expiries is Map ? expiries['futures'] : null;
    return Underlying(
      id: json['id'] as int,
      name: json['name'] as String? ?? '',
      kind: json['kind'] as String? ?? 'stock',
      spotInstrumentId: json['spot_instrument_id'] as int?,
      futuresExpiries: [
        if (futures is List)
          for (final date in futures)
            if (date is String) date,
      ],
    );
  }

  /// True for an index such as NIFTY.
  bool get isIndex => kind == 'index';
}
