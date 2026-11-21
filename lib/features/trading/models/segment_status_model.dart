/// One market segment's status, from `GET /paper-trading/segments`
/// (docs/paper-trading/PHASE_1_Foundation.md §9).
///
/// The server — not the app — decides which segment tabs exist and whether
/// each is open, so the client (admin) can switch segments on and off without
/// an app update.
class SegmentStatus {
  /// Segment key: `equity`, `futures`, `options`, `commodity`, or `ipo`
  /// (the `ipo` row only appears while IPO is enabled).
  final String key;

  /// Display name, e.g. "Equity".
  final String label;

  /// Whether the admin has switched this segment on. Disabled segments are
  /// still listed, but their tab must be hidden.
  final bool enabled;

  /// Whether the market is open right now.
  final bool isOpen;

  /// Opening time, `HH:mm` in the segment's timezone (e.g. "09:15").
  final String? openTime;

  /// Closing time, `HH:mm` (e.g. "15:30").
  final String? closeTime;

  /// When the market next opens, or `null` if open / disabled / unknown.
  final DateTime? nextOpenAt;

  /// Why the segment is closed: `disabled`, `weekend`, `holiday`,
  /// `outside_hours`, or `null` when open.
  final String? closedReason;

  /// Constructs a [SegmentStatus].
  const SegmentStatus({
    required this.key,
    required this.label,
    required this.enabled,
    required this.isOpen,
    this.openTime,
    this.closeTime,
    this.nextOpenAt,
    this.closedReason,
  });

  /// Builds a status from one entry of the `segments` list.
  factory SegmentStatus.fromJson(Map<String, dynamic> json) {
    return SegmentStatus(
      key: json['key'] as String,
      label: json['label'] as String? ?? json['key'] as String,
      enabled: json['enabled'] as bool? ?? false,
      isOpen: json['is_open'] as bool? ?? false,
      openTime: json['open_time'] as String?,
      closeTime: json['close_time'] as String?,
      nextOpenAt:
          DateTime.tryParse(json['next_open_at'] as String? ?? '')?.toLocal(),
      closedReason: json['closed_reason'] as String?,
    );
  }
}

/// The whole `/segments` answer: every segment plus the price-feed health.
class SegmentsInfo {
  /// All listed segments (enabled or not).
  final List<SegmentStatus> segments;

  /// `live` or `paused`. `paused` means the price feed is down — the app must
  /// show a "Prices paused" banner and not trust any displayed price.
  final String pricesStatus;

  /// Constructs a [SegmentsInfo].
  const SegmentsInfo({required this.segments, this.pricesStatus = 'live'});

  /// Builds the info from the API response body.
  factory SegmentsInfo.fromJson(Map<String, dynamic> json) {
    final list = (json['segments'] as List<dynamic>? ?? const [])
        .map((e) => SegmentStatus.fromJson(e as Map<String, dynamic>))
        .toList();
    return SegmentsInfo(
      segments: list,
      pricesStatus: json['prices_status'] as String? ?? 'live',
    );
  }

  /// True when the price feed is paused.
  bool get pricesPaused => pricesStatus == 'paused';

  /// The status for [key], or `null` if the server did not list it.
  SegmentStatus? byKey(String key) {
    for (final segment in segments) {
      if (segment.key == key) return segment;
    }
    return null;
  }
}
