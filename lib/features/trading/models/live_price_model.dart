import 'money_parsing.dart';

/// The latest price of one instrument, as pushed on the realtime price channel
/// (docs/paper-trading/PHASE_1 §4).
///
/// The socket sends only prices that CHANGED, as `{id, ltp, ch, chp, oi}`:
/// last traded price, change in rupees and change in percent. It does not send
/// high, low or `is_stale`, so those stay as the last REST load had them.
class LivePrice {
  /// Last traded price.
  final double ltp;

  /// Change since the previous close, in rupees. `null` if not sent.
  final double? change;

  /// Change since the previous close, in percent. `null` if not sent.
  final double? changePercent;

  /// When the app received it (local time). Not part of equality.
  final DateTime receivedAt;

  /// Constructs a [LivePrice].
  const LivePrice({
    required this.ltp,
    required this.receivedAt,
    this.change,
    this.changePercent,
  });

  /// Builds a price from one entry of the message's `prices` list, or returns
  /// `null` when the entry has no usable `id` and `ltp` (a malformed entry is
  /// skipped rather than crashing the feed).
  static ({int id, LivePrice price})? fromEntry(Object? entry, DateTime now) {
    if (entry is! Map) return null;
    final id = entry['id'];
    final ltp = parseMoney(entry['ltp']);
    if (id is! int || ltp == null || ltp <= 0) return null;
    return (
      id: id,
      price: LivePrice(
        ltp: ltp,
        change: parseMoney(entry['ch']),
        changePercent: parseMoney(entry['chp']),
        receivedAt: now,
      ),
    );
  }

  /// Two prices are equal when the numbers match, so a repeated identical tick
  /// does not make a row rebuild for nothing.
  @override
  bool operator ==(Object other) =>
      other is LivePrice &&
      other.ltp == ltp &&
      other.change == change &&
      other.changePercent == changePercent;

  @override
  int get hashCode => Object.hash(ltp, change, changePercent);
}
