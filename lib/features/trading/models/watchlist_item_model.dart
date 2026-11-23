import 'instrument_model.dart';
import 'money_parsing.dart';

/// One instrument on the user's watchlist, as returned by
/// `GET /paper-trading/watchlist` (docs/paper-trading/PHASE_1 §9).
class WatchlistItem {
  /// The watchlist row's own id (not the instrument's).
  final int id;

  /// The instrument's id — this is what add/remove use, and what identifies a
  /// star on a list row.
  final int instrumentId;

  /// When it was added, local time. The server lists oldest first.
  final DateTime? addedAt;

  /// The instrument with its latest price. An item of a segment the admin has
  /// since switched off stays listed with no price (shown as "Segment closed").
  final Instrument instrument;

  /// Constructs a [WatchlistItem].
  const WatchlistItem({
    required this.id,
    required this.instrumentId,
    required this.instrument,
    this.addedAt,
  });

  /// Builds an item from one entry of the API's `data` list (or from the
  /// `data` object `POST /watchlist` answers with).
  factory WatchlistItem.fromJson(Map<String, dynamic> json) {
    final instrumentJson = Map<String, dynamic>.from(json['instrument'] as Map);
    return WatchlistItem(
      id: json['id'] as int? ?? 0,
      instrumentId:
          json['instrument_id'] as int? ?? instrumentJson['id'] as int? ?? 0,
      addedAt: parseTimestamp(json['added_at']),
      instrument: Instrument.fromApi(instrumentJson),
    );
  }
}

/// The whole `GET /watchlist` answer.
class WatchlistResult {
  /// The items, oldest first (the list is not paginated).
  final List<WatchlistItem> items;

  /// The most instruments the watchlist may hold (admin setting, default 50).
  final int maxSize;

  /// `live` or `paused` — whether the price feed is healthy.
  final String pricesStatus;

  /// Constructs a [WatchlistResult].
  const WatchlistResult({
    required this.items,
    this.maxSize = 50,
    this.pricesStatus = 'live',
  });

  /// Builds the result from the API response.
  factory WatchlistResult.fromJson(Map<String, dynamic> json) {
    return WatchlistResult(
      items: (json['data'] as List? ?? [])
          .map((row) =>
              WatchlistItem.fromJson(Map<String, dynamic>.from(row as Map)))
          .toList(),
      maxSize: (json['max_size'] as num?)?.toInt() ?? 50,
      pricesStatus: json['prices_status'] as String? ?? 'live',
    );
  }
}
