import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../models/candle_model.dart';
import '../utils/chart_series.dart';

/// A horizontal guide line drawn across the chart (a Day's Targets level).
/// Purely visual: it never places an order (docs/paper-trading/PHASE_1 §6.7).
class ChartLevel {
  /// Short name drawn at the left end of the line, e.g. `R1`, `Pivot`.
  final String label;

  /// The price the line sits at.
  final double value;

  /// The line's colour.
  final Color color;

  /// Constructs a [ChartLevel].
  const ChartLevel({
    required this.label,
    required this.value,
    required this.color,
  });
}

/// One line of an indicator (for example the 20-candle average), with one value
/// per visible candle. A `null` value means "no value yet" and leaves a gap.
class ChartLine {
  /// One entry per visible candle, in the same order as the candles.
  final List<double?> values;

  /// The line's colour.
  final Color color;

  /// The line's thickness in pixels.
  final double width;

  /// Constructs a [ChartLine].
  const ChartLine(
      {required this.values, required this.color, this.width = 1.4});
}

/// A separate panel under the volume bars for an indicator that has its own
/// scale (RSI, MACD) — it cannot share the price axis.
class IndicatorPanel {
  /// Heading drawn at the top-left, e.g. `RSI 14  48.2`.
  final String title;

  /// The lines to draw (RSI line; MACD line and signal).
  final List<ChartLine> lines;

  /// Optional histogram bars drawn from zero (MACD), one per visible candle.
  final List<double?>? histogram;

  /// A fixed value range (RSI is always 0–100), or `null` to fit the data.
  final ({double min, double max})? fixedRange;

  /// Horizontal guide values drawn dashed with a label (RSI 30 and 70).
  final List<double> guides;

  /// Constructs an [IndicatorPanel].
  const IndicatorPanel({
    required this.title,
    required this.lines,
    this.histogram,
    this.fixedRange,
    this.guides = const [],
  });
}

/// How a chart's height is divided (see [CandleChartPainter.layoutFor]).
class ChartLayout {
  /// Height of the price area, from the top of the chart.
  final double priceBottom;

  /// Height of the volume bars panel.
  final double volumeHeight;

  /// Height of each indicator panel, or 0 when there was no room for them.
  final double panelHeight;

  /// Constructs a [ChartLayout].
  const ChartLayout({
    required this.priceBottom,
    required this.volumeHeight,
    required this.panelHeight,
  });
}

/// Draws a candlestick chart with a volume panel, a price axis on the right, a
/// time axis along the bottom, optional guide lines, the last price and a
/// crosshair on one selected candle.
///
/// WHY a hand-written painter instead of a charting package: this app runs on
/// a very new Flutter, where third-party chart packages are the most likely
/// thing to break, and ~150 lines of drawing code are easy to read and change.
/// The painter only DRAWS what it is given; scrolling, selecting and loading
/// live in `InstrumentChart`.
class CandleChartPainter extends CustomPainter {
  /// The candles to draw, oldest first, already cut to the visible window.
  final List<Candle> candles;

  /// True for intraday candles (time labels like `09:15`), false for daily
  /// ones (date labels like `20 Nov`).
  final bool intraday;

  /// Width of one candle slot in pixels. Candles sit against the right edge of
  /// the plot, newest last.
  final double slotWidth;

  /// Index (within [candles]) of the candle under the user's finger, or `null`.
  final int? selectedIndex;

  /// The live price, drawn as a dashed line with a tag on the axis; `null`
  /// draws nothing.
  final double? lastPrice;

  /// Guide lines to draw (only those inside the price range are shown).
  final List<ChartLevel> levels;

  /// Colour of rising candles and of the last-price tag when the price is up.
  final Color upColor;

  /// Colour of falling candles.
  final Color downColor;

  /// Colour of the grid lines.
  final Color gridColor;

  /// Colour of axis labels.
  final Color textColor;

  /// Constructs a [CandleChartPainter].
  CandleChartPainter({
    required this.candles,
    required this.intraday,
    required this.slotWidth,
    required this.upColor,
    required this.downColor,
    required this.gridColor,
    required this.textColor,
    this.selectedIndex,
    this.lastPrice,
    this.levels = const [],
    this.overlays = const [],
    this.panels = const [],
  });

  /// Lines drawn on top of the candles on the PRICE scale (moving averages,
  /// Bollinger Bands). Each has one value per visible candle.
  final List<ChartLine> overlays;

  /// Indicator panels (RSI, MACD) drawn under the volume bars, top to bottom.
  final List<IndicatorPanel> panels;

  /// Width reserved on the right for the price labels.
  static const double axisWidth = 58;

  /// Height reserved at the bottom for the time labels.
  static const double timeAxisHeight = 20;

  /// Height of the volume bars panel.
  static const double volumeHeight = 52;

  /// Preferred height of each indicator panel.
  static const double panelHeight = 84;

  /// Gap between stacked panels.
  static const double panelGap = 6;

  /// The total height a chart needs for [panelCount] indicator panels when the
  /// price area should be [priceHeight] tall. The widget uses this to size the
  /// drawing area, so adding an indicator makes the chart taller.
  static double heightFor(int panelCount, {double priceHeight = 240}) =>
      priceHeight +
      timeAxisHeight +
      panelGap +
      volumeHeight +
      panelCount * (panelHeight + panelGap);

  /// How a chart of [bottomArea] pixels (everything above the time labels) is
  /// split between the price area, the volume bars and [panelCount] indicator
  /// panels.
  ///
  /// The price area is the point of the chart, so it always keeps at least half
  /// the height (and 100 px where possible). The volume bars and indicator
  /// panels share what is left: at full size they get their preferred heights;
  /// when squeezed (a phone in landscape) they shrink, and if even a minimal
  /// panel will not fit, the panels are dropped (`panelHeight` 0) rather than
  /// drawn unreadably small.
  static ChartLayout layoutFor(double bottomArea, int panelCount) {
    final preferred = volumeHeight +
        panelGap +
        panelCount * (panelHeight + panelGap); // what we would like
    final minPrice = math.max(100.0, bottomArea * 0.5);
    final budget = bottomArea - minPrice; // room for volume + panels
    if (budget >= preferred) {
      return ChartLayout(
        priceBottom: bottomArea - preferred,
        volumeHeight: volumeHeight,
        panelHeight: panelCount == 0 ? 0 : panelHeight,
      );
    }
    // Squeezed: the volume bars take about a third of what is left…
    final volume = math.min(volumeHeight, math.max(18.0, budget * 0.3));
    var panelsRoom = budget - volume - panelGap;
    var each = 0.0;
    if (panelCount > 0) {
      each = (panelsRoom - panelCount * panelGap) / panelCount;
      if (each < 36) each = 0; // too small to read: drop the panels
    }
    final used =
        volume + panelGap + (each > 0 ? panelCount * (each + panelGap) : 0);
    return ChartLayout(
      priceBottom: math.max(40.0, bottomArea - used),
      volumeHeight: volume,
      panelHeight: each,
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    final plotRight = size.width - axisWidth;
    // Everything above the time labels.
    final bottomArea = size.height - timeAxisHeight;
    final layout = layoutFor(bottomArea, panels.length);
    final priceBottom = layout.priceBottom;
    final volumeBottom = priceBottom + panelGap + layout.volumeHeight;
    final eachPanel = layout.panelHeight;
    final range = priceRange(candles);

    double yFor(double price) =>
        priceBottom * (range.max - price) / (range.max - range.min);
    double xFor(int index) =>
        plotRight - (candles.length - index - 0.5) * slotWidth;

    _drawGrid(canvas, plotRight, priceBottom, range);
    _drawLevels(canvas, plotRight, range, yFor);
    _drawVolume(canvas, volumeBottom, layout.volumeHeight, xFor);
    _drawCandles(canvas, yFor, xFor);
    _drawOverlays(canvas, plotRight, priceBottom, yFor, xFor);
    if (intraday) _drawDayBreaks(canvas, bottomArea, xFor);
    _drawLastPrice(canvas, plotRight, range, yFor);
    // A panel height of 0 means there was no room: no panels are drawn.
    for (var i = 0; i < panels.length && eachPanel > 0; i++) {
      final top = volumeBottom + panelGap + i * (eachPanel + panelGap);
      _drawPanel(canvas, panels[i], plotRight, top, eachPanel, xFor);
    }
    _drawTimeAxis(canvas, bottomArea, xFor);
    _drawSelection(canvas, bottomArea, xFor);
  }

  /// The overlay lines (moving averages, Bollinger Bands) on the price scale.
  /// Clipped to the price area, so a band that runs off the top or bottom does
  /// not spill over the volume bars.
  void _drawOverlays(
    Canvas canvas,
    double plotRight,
    double priceBottom,
    double Function(double) yFor,
    double Function(int) xFor,
  ) {
    if (overlays.isEmpty) return;
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, plotRight, priceBottom));
    for (final line in overlays) {
      _polyline(canvas, line, xFor, yFor);
    }
    canvas.restore();
  }

  /// Draws [line] as a connected path through its values, lifting the pen at a
  /// `null` (no value yet).
  void _polyline(
    Canvas canvas,
    ChartLine line,
    double Function(int) xFor,
    double Function(double) yFor,
  ) {
    final path = Path();
    var penDown = false;
    for (var i = 0; i < line.values.length && i < candles.length; i++) {
      final value = line.values[i];
      if (value == null) {
        penDown = false;
        continue;
      }
      final point = Offset(xFor(i), yFor(value));
      if (penDown) {
        path.lineTo(point.dx, point.dy);
      } else {
        path.moveTo(point.dx, point.dy);
        penDown = true;
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = line.width
        ..strokeJoin = StrokeJoin.round,
    );
  }

  /// One indicator panel (RSI or MACD): a title, optional guide lines and
  /// histogram, and its own lines, each on the panel's own scale.
  void _drawPanel(
    Canvas canvas,
    IndicatorPanel panel,
    double plotRight,
    double top,
    double height,
    double Function(int) xFor,
  ) {
    if (height <= 12) return;
    final bottom = top + height;

    // The scale: fixed (RSI 0–100) or fitted to the data (MACD, always
    // including zero so the histogram has a baseline).
    var min = double.infinity;
    var max = double.negativeInfinity;
    if (panel.fixedRange != null) {
      min = panel.fixedRange!.min;
      max = panel.fixedRange!.max;
    } else {
      void take(double? v) {
        if (v == null) return;
        min = math.min(min, v);
        max = math.max(max, v);
      }

      for (final line in panel.lines) {
        line.values.forEach(take);
      }
      panel.histogram?.forEach(take);
      take(0);
      if (min == double.infinity) return; // nothing to draw yet
      if (max - min < 1e-9) {
        min -= 1;
        max += 1;
      }
      final margin = (max - min) * 0.1;
      min -= margin;
      max += margin;
    }
    double yFor(double v) => top + height * (max - v) / (max - min);

    // Frame: a faint top and bottom edge, and the scale at the right.
    final edge = Paint()
      ..color = gridColor
      ..strokeWidth = 0.6;
    canvas.drawLine(Offset(0, top), Offset(plotRight, top), edge);
    canvas.drawLine(Offset(0, bottom), Offset(plotRight, bottom), edge);
    _text(canvas, max.toStringAsFixed(1), Offset(plotRight + 4, top + 6),
        color: textColor, size: 9);
    _text(canvas, min.toStringAsFixed(1), Offset(plotRight + 4, bottom - 6),
        color: textColor, size: 9);

    for (final guide in panel.guides) {
      final y = yFor(guide);
      _dashedLine(canvas, Offset(0, y), Offset(plotRight, y), textColor);
      _text(canvas, guide.toStringAsFixed(0), Offset(plotRight + 4, y),
          color: textColor, size: 9);
    }

    // The histogram bars rise (green) or fall (red) from the zero line.
    final histogram = panel.histogram;
    if (histogram != null) {
      final zero = yFor(0);
      final w = math.max(1.0, slotWidth * 0.6);
      for (var i = 0; i < histogram.length && i < candles.length; i++) {
        final v = histogram[i];
        if (v == null) continue;
        final y = yFor(v);
        canvas.drawRect(
          Rect.fromLTRB(xFor(i) - w / 2, math.min(y, zero), xFor(i) + w / 2,
              math.max(y, zero)),
          Paint()
            ..color = (v >= 0 ? upColor : downColor).withValues(alpha: 0.45),
        );
      }
    }
    for (final line in panel.lines) {
      _polyline(canvas, line, xFor, yFor);
    }
    _text(canvas, panel.title, Offset(4, top + 8),
        color: textColor, size: 10, bold: true);
  }

  /// Five horizontal grid lines with their prices on the right axis.
  void _drawGrid(
    Canvas canvas,
    double plotRight,
    double priceBottom,
    ({double min, double max}) range,
  ) {
    final line = Paint()
      ..color = gridColor
      ..strokeWidth = 0.6;
    for (var i = 0; i <= 4; i++) {
      final y = priceBottom * i / 4;
      canvas.drawLine(Offset(0, y), Offset(plotRight, y), line);
      final price = range.max - (range.max - range.min) * i / 4;
      _text(canvas, price.toStringAsFixed(2), Offset(plotRight + 4, y),
          color: textColor, size: 10);
    }
  }

  /// Dashed guide lines (Day's Targets) with a small label at the left end.
  /// Lines outside the visible price range are skipped.
  void _drawLevels(
    Canvas canvas,
    double plotRight,
    ({double min, double max}) range,
    double Function(double) yFor,
  ) {
    // The y of the last label drawn. [levels] run from the highest price down,
    // so y only grows; a label is skipped when it would sit on the previous one.
    var lastLabelY = double.negativeInfinity;
    for (final level in levels) {
      if (level.value < range.min || level.value > range.max) continue;
      final y = yFor(level.value);
      _dashedLine(canvas, Offset(0, y), Offset(plotRight, y), level.color);
      // On a long daily chart all seven levels bunch together; drawing every
      // label would make an unreadable blob. The lines stay, and the Day's
      // Targets card lists every value.
      if (y - lastLabelY < 12) continue;
      lastLabelY = y;
      // Just BELOW the line, so a level at the very top of the chart does not
      // spill upwards over the readout text.
      _text(canvas, level.label, Offset(4, y + 2),
          color: level.color, size: 10, bold: true, anchorTop: true);
    }
  }

  /// Volume bars along the bottom, tinted by candle direction.
  void _drawVolume(
    Canvas canvas,
    double plotBottom,
    double volumeHeight,
    double Function(int) xFor,
  ) {
    final maxVolume = candles.map((c) => c.volume).fold<double>(0, math.max);
    if (maxVolume <= 0) return;
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final h = volumeHeight * (c.volume / maxVolume);
      final paint = Paint()
        ..color = (c.isUp ? upColor : downColor).withValues(alpha: 0.35);
      final w = math.max(1.0, slotWidth * 0.7);
      canvas.drawRect(
        Rect.fromLTWH(xFor(i) - w / 2, plotBottom - h, w, h),
        paint,
      );
    }
  }

  /// The candles: a thin wick from low to high and a body from open to close.
  void _drawCandles(
    Canvas canvas,
    double Function(double) yFor,
    double Function(int) xFor,
  ) {
    for (var i = 0; i < candles.length; i++) {
      final c = candles[i];
      final color = c.isUp ? upColor : downColor;
      final x = xFor(i);
      canvas.drawLine(
        Offset(x, yFor(c.high)),
        Offset(x, yFor(c.low)),
        Paint()
          ..color = color
          ..strokeWidth = 1.2,
      );
      final top = yFor(math.max(c.open, c.close));
      final bottom = yFor(math.min(c.open, c.close));
      final bodyWidth = math.max(1.0, slotWidth * 0.7);
      canvas.drawRect(
        Rect.fromLTRB(
          x - bodyWidth / 2,
          top,
          x + bodyWidth / 2,
          math.max(bottom, top + 1), // a flat candle is still visible
        ),
        Paint()..color = color,
      );
    }
  }

  /// The live price: a dashed line and a coloured tag on the price axis.
  void _drawLastPrice(
    Canvas canvas,
    double plotRight,
    ({double min, double max}) range,
    double Function(double) yFor,
  ) {
    final price = lastPrice;
    if (price == null || price < range.min || price > range.max) return;
    final y = yFor(price);
    final color = candles.last.isUp ? upColor : downColor;
    _dashedLine(canvas, Offset(0, y), Offset(plotRight, y), color);
    const tagHeight = 16.0;
    canvas.drawRect(
      Rect.fromLTWH(plotRight, y - tagHeight / 2, axisWidth, tagHeight),
      Paint()..color = color,
    );
    _text(canvas, price.toStringAsFixed(2), Offset(plotRight + 4, y),
        color: Colors.white, size: 10, bold: true);
  }

  /// A thin vertical divider with the date wherever an intraday chart moves
  /// from one trading day to the next. Without it, a window that spans Friday's
  /// close and today's session would show clock times that seem to jump
  /// backwards (15:25 then 09:15).
  void _drawDayBreaks(
    Canvas canvas,
    double plotBottom,
    double Function(int) xFor,
  ) {
    for (var i = 1; i < candles.length; i++) {
      final before = candles[i - 1].time;
      final after = candles[i].time;
      final sameDay = before.year == after.year &&
          before.month == after.month &&
          before.day == after.day;
      if (sameDay) continue;
      final x = (xFor(i - 1) + xFor(i)) / 2;
      canvas.drawLine(
        Offset(x, 0),
        Offset(x, plotBottom),
        Paint()
          ..color = textColor.withValues(alpha: 0.5)
          ..strokeWidth = 0.8,
      );
      _text(
        canvas,
        chartTimeLabel(after, intraday: false),
        Offset(x + 3, 2),
        color: textColor,
        size: 10,
        bold: true,
        anchorTop: true,
      );
    }
  }

  /// Up to four time labels spread evenly along the bottom.
  void _drawTimeAxis(
    Canvas canvas,
    double plotBottom,
    double Function(int) xFor,
  ) {
    const labels = 4;
    for (var i = 0; i < labels; i++) {
      final index = ((candles.length - 1) * i / (labels - 1)).round();
      _text(
        canvas,
        chartTimeLabel(candles[index].time, intraday: intraday),
        Offset(xFor(index), plotBottom + 4),
        color: textColor,
        size: 10,
        center: true,
        anchorTop: true,
      );
    }
  }

  /// A vertical line through the candle the user is touching.
  void _drawSelection(
    Canvas canvas,
    double plotBottom,
    double Function(int) xFor,
  ) {
    final index = selectedIndex;
    if (index == null || index < 0 || index >= candles.length) return;
    final x = xFor(index);
    _dashedLine(canvas, Offset(x, 0), Offset(x, plotBottom), textColor);
  }

  /// Draws a dashed line from [a] to [b].
  void _dashedLine(Canvas canvas, Offset a, Offset b, Color color) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.8)
      ..strokeWidth = 0.9;
    const dash = 5.0;
    const gap = 4.0;
    final total = (b - a).distance;
    final direction = (b - a) / total;
    for (var d = 0.0; d < total; d += dash + gap) {
      canvas.drawLine(
        a + direction * d,
        a + direction * math.min(d + dash, total),
        paint,
      );
    }
  }

  /// Draws [text] at [at]. By default it is vertically centred on `at.dy` and
  /// starts at `at.dx`; [center] centres it horizontally; [anchorTop] makes
  /// `at.dy` its top edge, and `anchorTop: false` makes it its bottom edge.
  void _text(
    Canvas canvas,
    String text,
    Offset at, {
    required Color color,
    required double size,
    bool bold = false,
    bool center = false,
    bool? anchorTop,
  }) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w400,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    final dx = center ? at.dx - painter.width / 2 : at.dx;
    final dy = anchorTop == null
        ? at.dy - painter.height / 2
        : (anchorTop ? at.dy : at.dy - painter.height);
    painter.paint(canvas, Offset(dx, dy));
  }

  @override
  bool shouldRepaint(CandleChartPainter old) =>
      old.candles != candles ||
      old.selectedIndex != selectedIndex ||
      old.lastPrice != lastPrice ||
      old.levels != levels ||
      old.overlays != overlays ||
      old.panels != panels ||
      old.slotWidth != slotWidth ||
      old.upColor != upColor;
}
