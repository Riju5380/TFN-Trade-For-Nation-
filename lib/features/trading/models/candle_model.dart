import 'money_parsing.dart';

/// One candlestick: the open, high, low and close of a price over one time
/// bucket (5 minutes, 15 minutes or a day), plus the traded volume.
///
/// From `GET /instruments/{id}/candles` (docs/paper-trading/PHASE_1 §9):
/// `time` is epoch SECONDS and the prices are 4-decimal strings.
class Candle {
  /// When the bucket STARTS, in local time (IST on an Indian phone).
  final DateTime time;

  /// First price in the bucket.
  final double open;

  /// Highest price in the bucket.
  final double high;

  /// Lowest price in the bucket.
  final double low;

  /// Last price in the bucket.
  final double close;

  /// Shares traded in the bucket.
  final double volume;

  /// Constructs a [Candle].
  const Candle({
    required this.time,
    required this.open,
    required this.high,
    required this.low,
    required this.close,
    this.volume = 0,
  });

  /// Builds a candle from one entry of the API's `candles` list, or returns
  /// `null` when the entry is unusable (a bad row is skipped, never a crash).
  static Candle? tryParse(Object? entry) {
    if (entry is! Map) return null;
    final seconds = entry['time'];
    final open = parseMoney(entry['open']);
    final high = parseMoney(entry['high']);
    final low = parseMoney(entry['low']);
    final close = parseMoney(entry['close']);
    if (seconds is! num ||
        open == null ||
        high == null ||
        low == null ||
        close == null) {
      return null;
    }
    return Candle(
      time: DateTime.fromMillisecondsSinceEpoch(seconds.toInt() * 1000),
      open: open,
      high: high,
      low: low,
      close: close,
      volume: parseMoney(entry['volume']) ?? 0,
    );
  }

  /// True when the price rose (or stayed level) over the bucket — drawn green.
  bool get isUp => close >= open;
}

/// What chart settings the server gives an instrument: which intervals it
/// supports and the trading session (docs/paper-trading/PHASE_1 §6.7).
class ChartConfig {
  /// The candle intervals the server accepts for this instrument, e.g.
  /// `5minute`, `15minute`, `day`. Asking for any other one is a 422.
  final List<String> intervals;

  /// The session as `HHmm-HHmm`, e.g. `0915-1530`. Informational.
  final String session;

  /// Constructs a [ChartConfig].
  const ChartConfig({required this.intervals, this.session = ''});

  /// The intervals the server gave for an ordinary share. Used only when the
  /// detail answer has no chart block.
  static const ChartConfig standard = ChartConfig(
    intervals: ['5minute', '15minute', 'day'],
    session: '0915-1530',
  );

  /// Reads the `chart` block of `GET /instruments/{id}` (the `data` object).
  factory ChartConfig.fromInstrumentJson(Map<String, dynamic> data) {
    final chart = data['chart'];
    if (chart is! Map) return standard;
    final intervals =
        (chart['intervals'] as List? ?? []).whereType<String>().toList();
    return ChartConfig(
      intervals: intervals.isEmpty ? standard.intervals : intervals,
      session: chart['session'] as String? ?? '',
    );
  }
}

/// A previous-day "Day's Targets" ladder: pivot, three resistance levels above
/// it and three support levels below, computed by the server from the last
/// trading day (`GET /instruments/{id}/day-targets`).
///
/// They are visual guides only: they never place an order.
class DayTargets {
  /// The trading day the levels are based on.
  final String basedOn;

  /// The central pivot level.
  final double pivot;

  /// Resistance levels, nearest first (R1 < R2 < R3).
  final double r1, r2, r3;

  /// Support levels, nearest first (S1 > S2 > S3).
  final double s1, s2, s3;

  /// Constructs [DayTargets].
  const DayTargets({
    required this.basedOn,
    required this.pivot,
    required this.r1,
    required this.r2,
    required this.r3,
    required this.s1,
    required this.s2,
    required this.s3,
  });

  /// Builds the ladder from the API response.
  factory DayTargets.fromJson(Map<String, dynamic> json) {
    double level(String key) => parseMoney(json[key]) ?? 0;
    return DayTargets(
      basedOn: json['based_on'] as String? ?? '',
      pivot: level('pivot'),
      r1: level('r1'),
      r2: level('r2'),
      r3: level('r3'),
      s1: level('s1'),
      s2: level('s2'),
      s3: level('s3'),
    );
  }
}

/// The parts of `GET /instruments/{id}` the detail page uses beyond what the
/// list already had: the best bid and ask, the chart settings and a couple of
/// order limits (docs/paper-trading/PHASE_1 §9).
class InstrumentDetail {
  /// Which candle intervals this instrument supports.
  final ChartConfig chart;

  /// The best price a buyer is offering right now. `null` for instruments with
  /// no order book (indices).
  final double? bid;

  /// The best price a seller is asking right now. `null` as for [bid].
  final double? ask;

  /// The largest quantity one order may have (exchange freeze limit).
  final int? freezeQuantity;

  /// The instrument's ISIN code.
  final String? isin;

  /// Units per lot (1 for a share). Positions carry contracts only, so this is
  /// what turns "75 contracts" back into "1 lot" for display.
  final int lotSize;

  /// Constructs an [InstrumentDetail].
  const InstrumentDetail({
    required this.chart,
    this.bid,
    this.ask,
    this.freezeQuantity,
    this.isin,
    this.lotSize = 1,
  });

  /// Used when the detail cannot be loaded: the standard chart settings and no
  /// bid/ask, so the chart still works.
  static const InstrumentDetail fallback =
      InstrumentDetail(chart: ChartConfig.standard);

  /// Reads the `data` object of the API answer.
  factory InstrumentDetail.fromJson(Map<String, dynamic> data) {
    return InstrumentDetail(
      chart: ChartConfig.fromInstrumentJson(data),
      bid: parseMoney(data['bid']),
      ask: parseMoney(data['ask']),
      freezeQuantity: (data['freeze_quantity'] as num?)?.toInt(),
      isin: data['isin'] as String?,
      lotSize: (data['lot_size'] as num?)?.toInt() ?? 1,
    );
  }

  /// The gap between the best ask and the best bid, or `null` when either is
  /// missing. Shown for information only.
  double? get spread => (bid != null && ask != null) ? ask! - bid! : null;
}
