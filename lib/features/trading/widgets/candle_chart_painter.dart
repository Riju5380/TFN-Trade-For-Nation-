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
  });

  /// Width reserved on the right for the price labels.
  static const double axisWidth = 58;

  /// Height reserved at the bottom for the time labels.
  static const double timeAxisHeight = 20;

  /// The share of the plot height given to the volume bars at the bottom.
  static const double volumeFraction = 0.18;

  @override
  void paint(Canvas canvas, Size size) {
    if (candles.isEmpty) return;

    final plotRight = size.width - axisWidth;
    final plotBottom = size.height - timeAxisHeight;
    final volumeHeight = plotBottom * volumeFraction;
    final priceBottom = plotBottom - volumeHeight - 6; // small gap
    final range = priceRange(candles);

    double yFor(double price) =>
        priceBottom * (range.max - price) / (range.max - range.min);
    double xFor(int index) =>
        plotRight - (candles.length - index - 0.5) * slotWidth;

    _drawGrid(canvas, plotRight, priceBottom, range);
    _drawLevels(canvas, plotRight, range, yFor);
    _drawVolume(canvas, plotBottom, volumeHeight, xFor);
    _drawCandles(canvas, yFor, xFor);
    if (intraday) _drawDayBreaks(canvas, plotBottom, xFor);
    _drawLastPrice(canvas, plotRight, range, yFor);
    _drawTimeAxis(canvas, plotBottom, xFor);
    _drawSelection(canvas, plotBottom, xFor);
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
      old.slotWidth != slotWidth ||
      old.upColor != upColor;
}
