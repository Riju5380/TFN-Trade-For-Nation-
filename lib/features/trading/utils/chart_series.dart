import 'dart:math' as math;

import '../models/candle_model.dart';

/// Pure helpers for the chart: no widgets, no network, so each rule is easy to
/// read and to test.

/// How many seconds one candle of [interval] covers, or 0 for an interval this
/// app does not know (then the last candle is simply not moved by live ticks).
int intervalSeconds(String interval) {
  switch (interval) {
    case '5minute':
      return 5 * 60;
    case '15minute':
      return 15 * 60;
    case 'day':
      return 24 * 60 * 60;
    default:
      return 0;
  }
}

/// Short label for an interval chip: `5minute` → `5m`, `day` → `1D`. An
/// unknown interval is shown as the server named it.
String intervalLabel(String interval) {
  switch (interval) {
    case '5minute':
      return '5m';
    case '15minute':
      return '15m';
    case 'day':
      return '1D';
    default:
      return interval;
  }
}

/// True for the intraday intervals (time-of-day labels on the time axis)
/// rather than daily candles (date labels).
bool isIntraday(String interval) => interval != 'day';

/// The date range to request for [interval], ending TODAY.
///
/// WHY today and not tomorrow: found on the live server — `to` = today returns
/// the candles of the session that is running right now, but any `to` in the
/// future makes the server return completed sessions only, silently dropping
/// today. (`from` must be an earlier day than today for the same reason.)
///
/// WHY these sizes: the server allows at most 90 days of intraday candles and
/// 3650 of daily ones (more is a 422), and a few sessions of 5-minute candles
/// or a year of daily ones fills a phone chart nicely with room to scroll back.
({DateTime from, DateTime to}) candleWindow(String interval, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final days = switch (interval) {
    '5minute' => 5,
    '15minute' => 10,
    'day' => 365,
    _ => 5,
  };
  return (from: today.subtract(Duration(days: days)), to: today);
}

/// How many candles to show at once for [interval]: one full session of 5-minute
/// candles (09:15–15:30 is 75), two sessions of 15-minute ones, and about three
/// months of daily candles. The user can scroll back for the rest.
int defaultVisibleCount(String interval) {
  switch (interval) {
    case '5minute':
      return 75;
    case '15minute':
      return 50;
    default:
      return 60;
  }
}

/// [candles] with the live price laid over the LAST candle, so the newest candle
/// moves as the market does.
///
/// Only the candle for the bucket that is running right now is touched
/// (`now` falls inside it); an old candle never changes. The close becomes the
/// live price and the high/low widen if the price went beyond them. Returns
/// [candles] unchanged when there is no live price or no running candle.
List<Candle> withLivePrice(
  List<Candle> candles,
  double? livePrice,
  String interval,
  DateTime now,
) {
  final seconds = intervalSeconds(interval);
  if (candles.isEmpty || livePrice == null || livePrice <= 0 || seconds == 0) {
    return candles;
  }
  final last = candles.last;
  final age = now.difference(last.time).inSeconds;
  if (age < 0 || age >= seconds) return candles; // not the running bucket
  final updated = Candle(
    time: last.time,
    open: last.open,
    high: math.max(last.high, livePrice),
    low: math.min(last.low, livePrice),
    close: livePrice,
    volume: last.volume,
  );
  return [...candles.sublist(0, candles.length - 1), updated];
}

/// The slice of [candles] to draw: [count] candles ending [offsetFromRight]
/// candles before the newest (0 = the newest at the right edge). The offset is
/// clamped, so scrolling can never run off either end.
List<Candle> visibleSlice(
  List<Candle> candles,
  int count,
  int offsetFromRight,
) {
  if (candles.isEmpty) return const [];
  final maxOffset = math.max(0, candles.length - count);
  final offset = offsetFromRight.clamp(0, maxOffset);
  final end = candles.length - offset;
  final start = math.max(0, end - count);
  return candles.sublist(start, end);
}

/// The price range to draw for [candles] (their lowest low to highest high),
/// with a small margin so candles do not touch the edges. A flat range (one
/// price) is widened a little so it still draws.
({double min, double max}) priceRange(List<Candle> candles) {
  if (candles.isEmpty) return (min: 0, max: 1);
  var low = candles.first.low;
  var high = candles.first.high;
  for (final c in candles) {
    low = math.min(low, c.low);
    high = math.max(high, c.high);
  }
  if (high - low < 0.01) {
    final pad = math.max(high.abs() * 0.01, 0.5);
    return (min: low - pad, max: high + pad);
  }
  final margin = (high - low) * 0.06;
  return (min: low - margin, max: high + margin);
}

/// A time-axis label: `09:15` for intraday candles, `20 Nov` for daily ones.
String chartTimeLabel(DateTime time, {required bool intraday}) {
  if (intraday) {
    final hh = time.hour.toString().padLeft(2, '0');
    final mm = time.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  return '${time.day} ${months[time.month - 1]}';
}

/// The widest one candle may be drawn, in pixels. A handful of candles (zoomed
/// right in, or early in the morning) would otherwise become a few giant
/// blocks.
const double maxCandleSlotWidth = 36;

/// The fewest candles that can be shown at once: zooming in stops here.
const double minVisibleCandles = 10;

/// The width of one candle slot when [count] candles share [plotWidth] pixels.
double candleSlotWidth(double plotWidth, double count) =>
    math.min(plotWidth / count, maxCandleSlotWidth);

/// The view after a pinch/zoom: how many candles are shown and how far the view
/// is scrolled back from the newest.
///
/// [factor] above 1 zooms in (fewer, wider candles), below 1 zooms out.
/// [focalX] is where the fingers are (pixels from the left of the plot): the
/// candle under them stays under them, so the chart seems to stretch around
/// the pinch rather than around its centre. The results are clamped so the view
/// can neither show fewer than [minVisibleCandles] nor more than [total], nor
/// scroll past either end.
({double count, double offset}) zoomViewport({
  required double count,
  required double offset,
  required double factor,
  required double plotWidth,
  required double focalX,
  required int total,
}) {
  final newCount = (count / factor)
      .clamp(
        minVisibleCandles,
        math.max(minVisibleCandles, total.toDouble()),
      )
      .toDouble();
  // How many candles from the right edge the focal point is, before and after.
  final fromRightBefore =
      (plotWidth - focalX) / candleSlotWidth(plotWidth, count);
  final fromRightAfter =
      (plotWidth - focalX) / candleSlotWidth(plotWidth, newCount);
  final newOffset = (offset + fromRightBefore - fromRightAfter)
      .clamp(0.0, math.max(0.0, total - newCount))
      .toDouble();
  return (count: newCount, offset: newOffset);
}

/// The scroll offset after dragging the chart by [dx] pixels: dragging right
/// reveals older candles. Clamped to the data.
double panOffset({
  required double offset,
  required double dx,
  required double slotWidth,
  required double count,
  required int total,
}) {
  return (offset + dx / slotWidth)
      .clamp(0.0, math.max(0.0, total - count))
      .toDouble();
}
