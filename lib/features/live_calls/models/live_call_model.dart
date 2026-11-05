/// Data model for the Live Calls feature in TFN (Trade For Nation).
///
/// Mirrors the `LiveCall` JSON shape returned by both `GET /live-calls` and
/// the Reverb realtime event — see `docs/LIVE_CALLS_GUIDE.md` §3. Replaces
/// the old `AdminMessage` model (a header + description), which modeled a
/// design the backend has since fully replaced with structured trading
/// calls (see REQUIREMENTS.md §5a).
library;

/// Which market segment a [LiveCall] belongs to — a fixed backend list
/// (§3), safe to switch on exhaustively.
enum LiveCallSegment { equity, futures, options, commodity, currency }

/// How long a [LiveCall] is meant to be held — also a fixed list.
enum LiveCallTimeFrame { intraday, swing, positional, longTerm }

/// Whether a [LiveCall] recommends buying or selling.
enum LiveCallAction { buy, sell }

/// For an Options [LiveCall]: whether it's a Call or a Put.
enum LiveCallOptionType { ce, pe }

/// Who currently qualifies to see a [LiveCall] — decided entirely
/// server-side at publish time (§5). Purely informational to the app; never
/// used to filter anything client-side.
enum LiveCallAudience { all, paperTrading, course, paperTradingOrCourse }

/// Whether a [LiveCall]'s validity window is just the day it was published,
/// or extends through a specific [LiveCall.validityDate].
enum LiveCallValidityType { today, tillDate }

/// A [LiveCall]'s current outcome. `scheduled` is a real backend value but
/// is never returned by the app-facing API (§3), so it has no case here.
enum LiveCallStatus {
  active,
  targetHit,
  stopLossHit,
  expired,
  closed,
  cancelled,
}

/// One structured trading recommendation posted by an Admin.
///
/// Returned in identical shape by both `GET /live-calls` (the REST backlog)
/// and the `.live.call.posted` realtime event, so one model/parser serves
/// both delivery paths (`docs/LIVE_CALLS_GUIDE.md` §6.5).
class LiveCall {
  /// Stable identifier — use as the list key/dedup key when merging the
  /// REST backlog with realtime events.
  final int id;

  /// The instrument's symbol, e.g. "ADANIPOWER". Free text, admin-entered —
  /// not validated against a real ticker list.
  final String symbol;

  /// The exchange the symbol trades on, e.g. "NSE" — optional.
  final String? exchange;

  /// The market segment this call belongs to.
  final LiveCallSegment segment;

  /// The recommended holding horizon.
  final LiveCallTimeFrame timeFrame;

  /// Buy or sell.
  final LiveCallAction action;

  /// Parsed from the backend's string-decimal field — never assume this
  /// arrives as a JSON number (§3).
  final double entryPrice;

  /// Parsed the same way as [entryPrice]; `null` if the admin left it unset.
  final double? targetPrice;

  /// Parsed the same way as [entryPrice]; `null` if the admin left it unset.
  final double? stopLoss;

  /// Only ever non-null when [segment] is [LiveCallSegment.options].
  final double? strikePrice;

  /// Only ever non-null when [segment] is [LiveCallSegment.options].
  final LiveCallOptionType? optionType;

  /// Only ever non-null when [segment] is [LiveCallSegment.options] or
  /// [LiveCallSegment.futures].
  final DateTime? expiryDate;

  /// The risk level's display name (e.g. "Low"/"Medium"/"High"). An
  /// admin-manageable list, NOT a fixed enum — render whatever string
  /// arrives verbatim, never hardcode a 3-way switch on this (§3).
  final String? riskLevel;

  /// Free-text note from the admin.
  final String? description;

  /// A ready-to-load chart image URL, or `null` if none was attached.
  final String? chartImageUrl;

  /// Who currently qualifies for this call — informational only, the app
  /// never filters on this itself (§5).
  final LiveCallAudience audience;

  /// Whether this call is valid only today, or through [validityDate].
  final LiveCallValidityType validityType;

  /// Only non-null when [validityType] is [LiveCallValidityType.tillDate].
  final DateTime? validityDate;

  /// This call's current outcome.
  final LiveCallStatus status;

  /// When the call actually went live — use this for sorting/display, not
  /// a `created_at` (which this response doesn't have at all).
  final DateTime publishedAt;

  /// Constructs a [LiveCall].
  const LiveCall({
    required this.id,
    required this.symbol,
    this.exchange,
    required this.segment,
    required this.timeFrame,
    required this.action,
    required this.entryPrice,
    this.targetPrice,
    this.stopLoss,
    this.strikePrice,
    this.optionType,
    this.expiryDate,
    this.riskLevel,
    this.description,
    this.chartImageUrl,
    required this.audience,
    required this.validityType,
    this.validityDate,
    required this.status,
    required this.publishedAt,
  });

  /// Parses a [LiveCall] from the backend's JSON object shape — identical
  /// whether it came from the REST backlog or a realtime event.
  factory LiveCall.fromJson(Map<String, dynamic> json) {
    return LiveCall(
      id: json['id'] as int,
      symbol: json['symbol'] as String,
      exchange: json['exchange'] as String?,
      segment: _segmentFromJson(json['segment'] as String),
      timeFrame: _timeFrameFromJson(json['time_frame'] as String),
      action: _actionFromJson(json['action'] as String),
      entryPrice: double.parse(json['entry_price'] as String),
      targetPrice: _parseNullableDecimal(json['target_price']),
      stopLoss: _parseNullableDecimal(json['stop_loss']),
      strikePrice: _parseNullableDecimal(json['strike_price']),
      optionType: json['option_type'] == null
          ? null
          : _optionTypeFromJson(json['option_type'] as String),
      expiryDate: json['expiry_date'] == null
          ? null
          : DateTime.parse(json['expiry_date'] as String),
      riskLevel: json['risk_level'] as String?,
      description: json['description'] as String?,
      chartImageUrl: json['chart_image_url'] as String?,
      audience: _audienceFromJson(json['audience'] as String),
      validityType: _validityTypeFromJson(json['validity_type'] as String),
      validityDate: json['validity_date'] == null
          ? null
          : DateTime.parse(json['validity_date'] as String),
      status: _statusFromJson(json['status'] as String),
      publishedAt: DateTime.parse(json['published_at'] as String),
    );
  }

  /// Parses a nullable string-decimal field (e.g. `strike_price`), which is
  /// `null` outright for segments it doesn't apply to.
  static double? _parseNullableDecimal(dynamic value) =>
      value == null ? null : double.parse(value as String);

  static LiveCallSegment _segmentFromJson(String value) {
    switch (value) {
      case 'equity':
        return LiveCallSegment.equity;
      case 'futures':
        return LiveCallSegment.futures;
      case 'options':
        return LiveCallSegment.options;
      case 'commodity':
        return LiveCallSegment.commodity;
      case 'currency':
        return LiveCallSegment.currency;
      default:
        throw FormatException('Unknown Live Call segment: $value');
    }
  }

  static LiveCallTimeFrame _timeFrameFromJson(String value) {
    switch (value) {
      case 'intraday':
        return LiveCallTimeFrame.intraday;
      case 'swing':
        return LiveCallTimeFrame.swing;
      case 'positional':
        return LiveCallTimeFrame.positional;
      case 'long_term':
        return LiveCallTimeFrame.longTerm;
      default:
        throw FormatException('Unknown Live Call time frame: $value');
    }
  }

  static LiveCallAction _actionFromJson(String value) {
    switch (value) {
      case 'buy':
        return LiveCallAction.buy;
      case 'sell':
        return LiveCallAction.sell;
      default:
        throw FormatException('Unknown Live Call action: $value');
    }
  }

  static LiveCallOptionType _optionTypeFromJson(String value) {
    switch (value) {
      case 'ce':
        return LiveCallOptionType.ce;
      case 'pe':
        return LiveCallOptionType.pe;
      default:
        throw FormatException('Unknown Live Call option type: $value');
    }
  }

  static LiveCallAudience _audienceFromJson(String value) {
    switch (value) {
      case 'all':
        return LiveCallAudience.all;
      case 'paper_trading':
        return LiveCallAudience.paperTrading;
      case 'course':
        return LiveCallAudience.course;
      case 'paper_trading_or_course':
        return LiveCallAudience.paperTradingOrCourse;
      default:
        throw FormatException('Unknown Live Call audience: $value');
    }
  }

  static LiveCallValidityType _validityTypeFromJson(String value) {
    switch (value) {
      case 'today':
        return LiveCallValidityType.today;
      case 'till_date':
        return LiveCallValidityType.tillDate;
      default:
        throw FormatException('Unknown Live Call validity type: $value');
    }
  }

  static LiveCallStatus _statusFromJson(String value) {
    switch (value) {
      case 'active':
        return LiveCallStatus.active;
      case 'target_hit':
        return LiveCallStatus.targetHit;
      case 'stop_loss_hit':
        return LiveCallStatus.stopLossHit;
      case 'expired':
        return LiveCallStatus.expired;
      case 'closed':
        return LiveCallStatus.closed;
      case 'cancelled':
        return LiveCallStatus.cancelled;
      default:
        throw FormatException('Unknown Live Call status: $value');
    }
  }
}

/// Short display labels for [LiveCallSegment] — safe to hardcode since it's
/// a fixed backend list (§3), unlike [LiveCall.riskLevel].
extension LiveCallSegmentLabel on LiveCallSegment {
  /// A human-readable label for this segment, e.g. "Options".
  String get label => switch (this) {
        LiveCallSegment.equity => 'Equity',
        LiveCallSegment.futures => 'Futures',
        LiveCallSegment.options => 'Options',
        LiveCallSegment.commodity => 'Commodity',
        LiveCallSegment.currency => 'Currency',
      };
}

/// Short display labels for [LiveCallTimeFrame].
extension LiveCallTimeFrameLabel on LiveCallTimeFrame {
  /// A human-readable label for this time frame, e.g. "Long Term".
  String get label => switch (this) {
        LiveCallTimeFrame.intraday => 'Intraday',
        LiveCallTimeFrame.swing => 'Swing',
        LiveCallTimeFrame.positional => 'Positional',
        LiveCallTimeFrame.longTerm => 'Long Term',
      };
}

/// Short display labels for [LiveCallOptionType].
extension LiveCallOptionTypeLabel on LiveCallOptionType {
  /// "CE" or "PE", as traders expect to read them.
  String get label => switch (this) {
        LiveCallOptionType.ce => 'CE',
        LiveCallOptionType.pe => 'PE'
      };
}

/// Short display labels for [LiveCallStatus].
extension LiveCallStatusLabel on LiveCallStatus {
  /// A human-readable label for this status, e.g. "Target Hit".
  String get label => switch (this) {
        LiveCallStatus.active => 'Active',
        LiveCallStatus.targetHit => 'Target Hit',
        LiveCallStatus.stopLossHit => 'Stop Loss Hit',
        LiveCallStatus.expired => 'Expired',
        LiveCallStatus.closed => 'Closed',
        LiveCallStatus.cancelled => 'Cancelled',
      };
}
