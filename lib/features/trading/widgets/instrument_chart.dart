import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../models/candle_model.dart';
import '../models/indicator_settings_model.dart';
import '../models/instrument_model.dart';
import '../providers/chart_indicators_provider.dart';
import '../providers/chart_provider.dart';
import '../utils/chart_series.dart';
import '../utils/indicators.dart';
import '../utils/trade_format.dart';
import 'candle_chart_painter.dart';
import 'indicators_sheet.dart';

/// The candlestick chart on an instrument's detail page and on the full-screen
/// chart page (docs/paper-trading/PHASE_1 §6.7).
///
/// - **Intervals:** 5m / 15m / 1D, as the server allows. The newest candle
///   follows the live price.
/// - **Move around:** drag sideways to scroll back in time; pinch with two
///   fingers (or use the zoom buttons, or the mouse wheel) to zoom; double-tap
///   to fit the chart again; touch and hold to read one candle.
/// - **Indicators:** SMA, EMA, Bollinger Bands on the price; RSI and MACD in
///   their own panels (the Indicators button opens the sheet).
/// - **Day's Targets** are drawn as dashed guide lines. All guides and
///   indicators are visual only — they never place an order.
///
/// With [fullScreen] the chart fills the space it is given instead of using a
/// fixed height, and the button to open the full-screen page is hidden.
class InstrumentChart extends ConsumerStatefulWidget {
  /// The instrument, already carrying its live price (the detail page passes
  /// the live-merged copy), so the last candle can follow it.
  final Instrument instrument;

  /// The interval to start on (the full-screen page opens on the one the user
  /// was looking at). `null` starts on 5 minutes.
  final String? initialInterval;

  /// True on the full-screen page: fill the available height.
  final bool fullScreen;

  /// Called with the current interval when the user taps the expand button.
  /// `null` hides the button (the full-screen page itself passes `null`).
  final void Function(String interval)? onOpenFullScreen;

  /// Constructs an [InstrumentChart]. [instrument] must have a server `id`.
  const InstrumentChart({
    super.key,
    required this.instrument,
    this.initialInterval,
    this.fullScreen = false,
    this.onOpenFullScreen,
  });

  @override
  ConsumerState<InstrumentChart> createState() => _InstrumentChartState();
}

class _InstrumentChartState extends ConsumerState<InstrumentChart> {
  /// The interval the user picked, or `null` for the starting one.
  String? _interval;

  /// How many candles the user zoomed to, or `null` for the default for the
  /// interval. A double so a pinch can change it smoothly.
  double? _count;

  /// How many candles the view is scrolled back from the newest.
  double _offset = 0;

  /// Index of the touched candle within the visible slice, or `null`.
  int? _selected;

  /// Whether the Day's Targets guide lines are drawn.
  bool _showLevels = true;

  // ---- measurements taken while building, used by the touch handlers ----

  /// Width of the drawing area without the price axis.
  double _plotWidth = 0;

  /// How many candles exist in total (after the live merge).
  int _total = 0;

  /// How many candles are shown right now.
  double _effectiveCount = 0;

  /// Width of one candle slot right now.
  double _slot = 1;

  // ---- touch state ----

  /// Where each finger currently is (local to the chart), by pointer id.
  final Map<int, Offset> _pointers = {};

  /// The start of a two-finger pinch: finger distance, the view at that moment
  /// and where the fingers were. `null` when not pinching.
  ({double distance, double count, double offset, double focalX})? _pinch;

  /// Leftover drag distance not yet worth a whole candle is kept in the offset
  /// (a double), so no separate remainder is needed.
  static const double _embeddedPriceHeight = 240;

  /// Picks the interval to show: the user's choice, else the starting one,
  /// else 5 minutes when the server offers it, else the first it offers.
  String _activeInterval(List<String> intervals) {
    for (final candidate in [_interval, widget.initialInterval, '5minute']) {
      if (candidate != null && intervals.contains(candidate)) return candidate;
    }
    return intervals.first;
  }

  /// Switches interval and returns the view to the newest candles, unzoomed.
  void _pick(String interval) {
    setState(() {
      _interval = interval;
      _resetView();
    });
  }

  /// Back to the default zoom, scrolled to the newest candle.
  void _resetView() {
    _count = null;
    _offset = 0;
    _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.instrument.id!;
    final config = ref.watch(chartConfigProvider(id)).valueOrNull;
    final intervals = (config ?? ChartConfig.standard).intervals;
    final interval = _activeInterval(intervals);
    final settings = ref.watch(chartIndicatorsProvider);
    final candles = ref.watch(candlesProvider((
      instrumentId: id,
      interval: interval,
    )));
    final targets = ref.watch(dayTargetsProvider(id)).valueOrNull;

    // A phone on its side is short: squeeze the controls onto one row and the
    // readout onto one line so the chart keeps most of the screen.
    final compact = widget.fullScreen &&
        MediaQuery.of(context).orientation == Orientation.landscape;

    final body = candles.when(
      loading: () => _box(const CircularProgressIndicator()),
      error: (error, _) => _box(
        AppInlineMessage(
          message: _errorText(error),
          icon: Icons.cloud_off_rounded,
          onRetry: () => ref.invalidate(candlesProvider),
        ),
      ),
      data: (loaded) => _chart(loaded, interval, targets, settings, compact),
    );

    return Column(
      mainAxisSize: widget.fullScreen ? MainAxisSize.max : MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (compact)
          _compactControls(
            intervals,
            interval,
            settings,
            hasTargets: targets != null,
          )
        else ...[
          _intervalRow(intervals, interval, hasTargets: targets != null),
          _toolbar(interval, settings),
        ],
        const SizedBox(height: 4),
        if (widget.fullScreen) Expanded(child: body) else body,
      ],
    );
  }

  /// Everything on ONE row for a phone in landscape: interval chips, the
  /// Indicators button, the zoom buttons and the Levels switch.
  Widget _compactControls(
    List<String> intervals,
    String active,
    IndicatorSettings settings, {
    required bool hasTargets,
  }) {
    return SizedBox(
      height: 44,
      child: Row(
        children: [
          for (final interval in intervals) ...[
            ChoiceChip(
              visualDensity: VisualDensity.compact,
              label: Text(intervalLabel(interval)),
              selected: interval == active,
              onSelected: (_) => _pick(interval),
            ),
            const SizedBox(width: 6),
          ],
          ..._toolbarItems(active, settings),
          if (hasTargets)
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: const Text('Levels'),
              selected: _showLevels,
              onSelected: (value) => setState(() => _showLevels = value),
            ),
        ],
      ),
    );
  }

  /// The interval chips and the Levels switch.
  Widget _intervalRow(
    List<String> intervals,
    String active, {
    required bool hasTargets,
  }) {
    return Row(
      children: [
        for (final interval in intervals) ...[
          ChoiceChip(
            label: Text(intervalLabel(interval)),
            selected: interval == active,
            onSelected: (_) => _pick(interval),
          ),
          const SizedBox(width: 8),
        ],
        const Spacer(),
        if (hasTargets)
          FilterChip(
            label: const Text('Levels'),
            selected: _showLevels,
            onSelected: (value) => setState(() => _showLevels = value),
          ),
      ],
    );
  }

  /// The row under the chips: Indicators, zoom out / in / fit, and expand.
  Widget _toolbar(String interval, IndicatorSettings settings) {
    return Row(children: _toolbarItems(interval, settings));
  }

  /// The toolbar buttons, shared by the normal and the compact (landscape)
  /// layouts: Indicators, then a spacer, then zoom out / in / fit and expand.
  List<Widget> _toolbarItems(String interval, IndicatorSettings settings) {
    final zoomed = _count != null || _offset > 0;
    return [
      TextButton.icon(
        onPressed: () => showIndicatorsSheet(context),
        icon: const Icon(Icons.insights_rounded, size: 18),
        label: Text(
          settings.activeCount == 0
              ? 'Indicators'
              : 'Indicators (${settings.activeCount})',
        ),
      ),
      const Spacer(),
      IconButton(
        tooltip: 'Zoom out',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.zoom_out_rounded),
        onPressed: () => _zoomBy(1 / 1.4),
      ),
      IconButton(
        tooltip: 'Zoom in',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.zoom_in_rounded),
        onPressed: () => _zoomBy(1.4),
      ),
      if (zoomed)
        IconButton(
          tooltip: 'Fit chart',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.fit_screen_rounded),
          onPressed: () => setState(_resetView),
        ),
      if (widget.onOpenFullScreen != null)
        IconButton(
          tooltip: 'Full screen chart',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.open_in_full_rounded),
          onPressed: () => widget.onOpenFullScreen!(interval),
        ),
    ];
  }

  /// Zooms by [factor] (above 1 zooms in) around the newest candle (the right
  /// edge), as the zoom buttons do.
  void _zoomBy(double factor, {double? focalX}) {
    if (_total == 0 || _plotWidth <= 0) return;
    final result = zoomViewport(
      count: _effectiveCount,
      offset: _offset,
      factor: factor,
      plotWidth: _plotWidth,
      focalX: focalX ?? _plotWidth,
      total: _total,
    );
    setState(() {
      _count = result.count;
      _offset = result.offset;
      _selected = null;
    });
  }

  /// A fixed-height box (or a filling one on the full-screen page) centring
  /// [child] while loading or on an error.
  Widget _box(Widget child) {
    final centred = Center(child: child);
    return widget.fullScreen
        ? centred
        : SizedBox(
            height: CandleChartPainter.heightFor(
              0,
              priceHeight: _embeddedPriceHeight,
            ),
            child: centred,
          );
  }

  /// Readable text for a failed candle request.
  String _errorText(Object error) {
    if (error is ApiException) {
      return error.body['reason'] == 'segment_disabled'
          ? 'The chart is not available right now.'
          : error.message;
    }
    return 'Could not reach the server. Check your connection.';
  }

  /// The readout plus the drawing area, for loaded candles.
  Widget _chart(
    List<Candle> loaded,
    String interval,
    DayTargets? targets,
    IndicatorSettings settings,
    bool compact,
  ) {
    if (loaded.isEmpty) {
      return _box(Text(
        'No chart data yet for this period.',
        style: Theme.of(context).textTheme.bodyMedium,
      ));
    }
    // The newest candle follows the live price.
    final live = widget.instrument.isStale ? null : widget.instrument.price;
    final candles = withLivePrice(loaded, live, interval, DateTime.now());

    // The view: how many candles, scrolled back by how much.
    _total = candles.length;
    _effectiveCount = math.min(
      _count ?? defaultVisibleCount(interval).toDouble(),
      _total.toDouble(),
    );
    final countInt = math.max(1, _effectiveCount.round());
    final offsetInt =
        _offset.clamp(0.0, math.max(0.0, _total - _effectiveCount)).round();
    final visible = visibleSlice(candles, countInt, offsetInt);
    final selected =
        _selected != null && _selected! < visible.length ? _selected : null;
    final shownInVisible = selected ?? visible.length - 1;
    // Where the shown candle sits in the FULL list (indicators are per candle).
    final shownIndex = _total - offsetInt - visible.length + shownInVisible;

    final indicators = computeIndicators(candles, settings);
    final scheme = Theme.of(context).colorScheme;
    Series cut(Series? series) =>
        series == null ? const [] : sliceSeries(series, countInt, offsetInt);
    final overlays = _overlays(indicators, scheme, cut);
    final panels = _panels(indicators, scheme, cut, shownIndex);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: widget.fullScreen ? MainAxisSize.max : MainAxisSize.min,
      children: [
        _readout(
          visible[shownInVisible],
          interval,
          isSelection: selected != null,
          indicators: indicators,
          shownIndex: shownIndex,
          compact: compact,
        ),
        const SizedBox(height: 6),
        if (widget.fullScreen)
          Expanded(
            child: _drawingArea(
              visible,
              interval,
              selected,
              live,
              targets,
              overlays,
              panels,
              settings,
            ),
          )
        else
          _drawingArea(
            visible,
            interval,
            selected,
            live,
            targets,
            overlays,
            panels,
            settings,
          ),
      ],
    );
  }

  /// The overlay lines (moving averages, Bollinger Bands) for the visible
  /// candles, with colours from the theme.
  List<ChartLine> _overlays(
    ChartIndicators ind,
    ColorScheme scheme,
    Series Function(Series?) cut,
  ) {
    final band = scheme.onSurfaceVariant.withValues(alpha: 0.7);
    return [
      if (ind.bollingerUpper != null) ...[
        ChartLine(values: cut(ind.bollingerUpper), color: band, width: 1),
        ChartLine(values: cut(ind.bollingerLower), color: band, width: 1),
        ChartLine(
          values: cut(ind.bollingerMid),
          color: band.withValues(alpha: 0.45),
          width: 1,
        ),
      ],
      if (ind.sma20 != null)
        ChartLine(values: cut(ind.sma20), color: scheme.tertiary),
      if (ind.ema20 != null)
        ChartLine(values: cut(ind.ema20), color: scheme.secondary),
    ];
  }

  /// The RSI and MACD panels, each titled with its value at the shown candle.
  List<IndicatorPanel> _panels(
    ChartIndicators ind,
    ColorScheme scheme,
    Series Function(Series?) cut,
    int shownIndex,
  ) {
    String at(Series? series, [int digits = 1]) {
      if (series == null || shownIndex < 0 || shownIndex >= series.length) {
        return '—';
      }
      return series[shownIndex]?.toStringAsFixed(digits) ?? '—';
    }

    return [
      if (ind.rsi14 != null)
        IndicatorPanel(
          title: 'RSI 14   ${at(ind.rsi14)}',
          lines: [ChartLine(values: cut(ind.rsi14), color: scheme.primary)],
          fixedRange: (min: 0, max: 100),
          guides: const [30, 70],
        ),
      if (ind.macdLine != null)
        IndicatorPanel(
          title: 'MACD 12,26,9   ${at(ind.macdLine, 2)} / '
              '${at(ind.macdSignal, 2)}',
          lines: [
            ChartLine(values: cut(ind.macdLine), color: scheme.primary),
            ChartLine(values: cut(ind.macdSignal), color: scheme.tertiary),
          ],
          histogram: cut(ind.macdHistogram),
        ),
    ];
  }

  /// The touchable canvas: the painter wrapped in the gesture handling.
  Widget _drawingArea(
    List<Candle> visible,
    String interval,
    int? selected,
    double? live,
    DayTargets? targets,
    List<ChartLine> overlays,
    List<IndicatorPanel> panels,
    IndicatorSettings settings,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = widget.fullScreen
            ? constraints.maxHeight
            : CandleChartPainter.heightFor(
                settings.panelCount,
                priceHeight: _embeddedPriceHeight,
              );
        _plotWidth = constraints.maxWidth - CandleChartPainter.axisWidth;
        _slot = candleSlotWidth(_plotWidth, visible.length.toDouble());
        final slot = _slot;
        final plotWidth = _plotWidth;
        // When the chart is too short (a phone in landscape) the painter drops
        // the indicator panels; say so, or "Indicators (3)" with nothing drawn
        // would look broken.
        final panelsHidden = settings.panelCount > 0 &&
            CandleChartPainter.layoutFor(
                  height - CandleChartPainter.timeAxisHeight,
                  settings.panelCount,
                ).panelHeight ==
                0;
        final surface = Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerEnd,
          onPointerCancel: _onPointerEnd,
          onPointerSignal: _onPointerSignal,
          child: GestureDetector(
            key: const ValueKey('candle-chart'),
            // Drag sideways to move back and forward in time (ignored while
            // two fingers are pinching).
            onHorizontalDragUpdate: (d) => _drag(d.delta.dx),
            // Double-tap to fit the chart again.
            onDoubleTap: () => setState(_resetView),
            // Touch and hold to inspect one candle.
            onLongPressStart: (d) =>
                _select(d.localPosition.dx, plotWidth, slot, visible.length),
            onLongPressMoveUpdate: (d) =>
                _select(d.localPosition.dx, plotWidth, slot, visible.length),
            onLongPressEnd: (_) => setState(() => _selected = null),
            child: CustomPaint(
              size: Size(constraints.maxWidth, height),
              painter: CandleChartPainter(
                candles: visible,
                intraday: isIntraday(interval),
                slotWidth: slot,
                selectedIndex: selected,
                lastPrice: _offset < 0.5 ? live : null,
                levels: _showLevels && targets != null
                    ? _levelsFor(targets, scheme)
                    : const [],
                overlays: overlays,
                panels: panels,
                upColor: TradingColors.forScheme(scheme).gain,
                downColor: TradingColors.forScheme(scheme).loss,
                gridColor: scheme.outlineVariant.withValues(alpha: 0.5),
                textColor: scheme.onSurfaceVariant,
              ),
            ),
          ),
        );
        // A raw Listener (above) sees every finger without joining the gesture
        // arena, so a two-finger pinch works without taking over the page's
        // one-finger scrolling (a scale gesture would).
        return SizedBox(
          height: height,
          child: Stack(
            children: [
              Positioned.fill(child: surface),
              if (panelsHidden)
                Positioned(
                  right: CandleChartPainter.axisWidth + 6,
                  top: 4,
                  child: IgnorePointer(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.surface.withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        'RSI / MACD hidden — rotate to portrait to see them',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                              color: scheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  /// The seven Day's Targets lines: resistances red, supports green, pivot amber.
  List<ChartLevel> _levelsFor(DayTargets t, ColorScheme scheme) {
    final up = TradingColors.forScheme(scheme).gain.withValues(alpha: 0.7);
    final down = TradingColors.forScheme(scheme).loss.withValues(alpha: 0.7);
    return [
      ChartLevel(label: 'R3', value: t.r3, color: down),
      ChartLevel(label: 'R2', value: t.r2, color: down),
      ChartLevel(label: 'R1', value: t.r1, color: down),
      ChartLevel(label: 'Pivot', value: t.pivot, color: scheme.tertiary),
      ChartLevel(label: 'S1', value: t.s1, color: up),
      ChartLevel(label: 'S2', value: t.s2, color: up),
      ChartLevel(label: 'S3', value: t.s3, color: up),
    ];
  }

  // ---------------------------------------------------------------- touch ----

  /// A finger went down: remember it, and if it is the second one, start a
  /// pinch from the current view.
  void _onPointerDown(PointerDownEvent event) {
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2) _startPinch();
  }

  /// A finger moved: update it, and while two fingers are down, zoom.
  void _onPointerMove(PointerMoveEvent event) {
    if (!_pointers.containsKey(event.pointer)) return;
    _pointers[event.pointer] = event.localPosition;
    if (_pointers.length == 2) _updatePinch();
  }

  /// A finger lifted or the touch was cancelled: forget it, and end the pinch
  /// once fewer than two fingers remain.
  void _onPointerEnd(PointerEvent event) {
    _pointers.remove(event.pointer);
    if (_pointers.length < 2) _pinch = null;
  }

  /// The mouse wheel (or a trackpad scroll): zoom around the pointer.
  void _onPointerSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent) return;
    _zoomBy(math.exp(-event.scrollDelta.dy / 400),
        focalX: event.localPosition.dx);
  }

  /// Records the starting finger distance, view and focal point of a pinch.
  void _startPinch() {
    final points = _pointers.values.toList();
    _pinch = (
      distance: (points[0] - points[1]).distance,
      count: _effectiveCount,
      offset: _offset,
      focalX: (points[0].dx + points[1].dx) / 2,
    );
  }

  /// Zooms by how much the fingers have spread or closed since the pinch
  /// started. Measured from the START each time (not step by step), so the
  /// result does not drift.
  void _updatePinch() {
    final start = _pinch;
    if (start == null || start.distance <= 0 || _total == 0) return;
    final points = _pointers.values.toList();
    final distance = (points[0] - points[1]).distance;
    final result = zoomViewport(
      count: start.count,
      offset: start.offset,
      factor: distance / start.distance,
      plotWidth: _plotWidth,
      focalX: start.focalX,
      total: _total,
    );
    setState(() {
      _count = result.count;
      _offset = result.offset;
      _selected = null;
    });
  }

  /// Scrolls the view: dragging right reveals older candles.
  void _drag(double dx) {
    if (_pointers.length >= 2 || _total == 0) return; // a pinch, not a drag
    setState(() {
      _offset = panOffset(
        offset: _offset,
        dx: dx,
        slotWidth: _slot,
        count: _effectiveCount,
        total: _total,
      );
      _selected = null;
    });
  }

  /// Selects the candle under the finger at horizontal position [dx].
  void _select(double dx, double plotWidth, double slot, int visibleCount) {
    final fromRight = ((plotWidth - dx) / slot).floor();
    final index =
        (visibleCount - 1 - fromRight).clamp(0, visibleCount - 1).toInt();
    setState(() => _selected = index);
  }

  // -------------------------------------------------------------- readout ----

  /// Up to three lines above the chart for the touched candle (or the newest):
  /// prices; volume · time · hint; and the values of any overlay indicators.
  Widget _readout(
    Candle c,
    String interval, {
    required bool isSelection,
    required ChartIndicators indicators,
    required int shownIndex,
    required bool compact,
  }) {
    final theme = Theme.of(context);
    final trading = TradingColors.of(context);
    final color = c.isUp ? trading.gain : trading.loss;
    String p(double v) => v.toStringAsFixed(2);
    final when = isIntraday(interval)
        ? formatDateTime(c.time)
        : chartTimeLabel(c.time, intraday: false);
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    final figures = theme.textTheme.bodySmall?.copyWith(
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    String? value(String name, Series? series) {
      if (series == null || shownIndex < 0 || shownIndex >= series.length) {
        return null;
      }
      final v = series[shownIndex];
      return v == null ? null : '$name ${p(v)}';
    }

    final overlayValues = [
      value('SMA 20', indicators.sma20),
      value('EMA 20', indicators.ema20),
      if (indicators.bollingerUpper != null)
        'BB ${value('', indicators.bollingerUpper)?.trim() ?? '—'}'
            ' / ${value('', indicators.bollingerLower)?.trim() ?? '—'}',
    ].whereType<String>().toList();

    // Landscape: everything on ONE line (the screen is short).
    if (compact) {
      return Text.rich(
        TextSpan(
          style: figures,
          children: [
            TextSpan(text: 'O ${p(c.open)}  H ${p(c.high)}  L ${p(c.low)}  '),
            TextSpan(
              text: 'C ${p(c.close)}',
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
            TextSpan(text: '  ·  Vol ${_volume(c.volume)}  ·  $when'),
            if (overlayValues.isNotEmpty)
              TextSpan(text: '  ·  ${overlayValues.join("  ·  ")}'),
          ],
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      );
    }
    // Portrait: several short lines (prices; volume · time · hint; indicator
    // values) so a long date never wraps in the middle.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text.rich(
          TextSpan(
            style: figures,
            children: [
              TextSpan(text: 'O ${p(c.open)}  H ${p(c.high)}  L ${p(c.low)}  '),
              TextSpan(
                text: 'C ${p(c.close)}',
                style: TextStyle(color: color, fontWeight: FontWeight.w700),
              ),
            ],
          ),
        ),
        Text(
          'Vol ${_volume(c.volume)}  ·  $when'
          '${isSelection ? '' : '  ·  hold to inspect, pinch to zoom'}',
          style: muted,
        ),
        if (overlayValues.isNotEmpty)
          Text(overlayValues.join('  ·  '), style: figures),
      ],
    );
  }

  /// A compact volume for the readout line: 46.4K, 1.63M (a long exact count
  /// would not fit on one line).
  String _volume(double v) {
    if (v >= 1000000) return '${(v / 1000000).toStringAsFixed(2)}M';
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }
}
