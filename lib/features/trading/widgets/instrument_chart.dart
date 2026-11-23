import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/app_inline_message.dart';
import '../models/candle_model.dart';
import '../models/instrument_model.dart';
import '../providers/chart_provider.dart';
import '../utils/chart_series.dart';
import '../utils/trade_format.dart';
import 'candle_chart_painter.dart';

/// The candlestick chart on an instrument's detail page
/// (docs/paper-trading/PHASE_1 §6.7).
///
/// Shows candles and volume for the chosen interval (5m / 15m / 1D, as the
/// server allows), with the Day's Targets drawn as dashed guide lines. The
/// newest candle follows the live price. Drag sideways to scroll back in time;
/// touch and hold to read one candle's open, high, low, close and volume.
///
/// The guide lines are visual only — they never place an order.
class InstrumentChart extends ConsumerStatefulWidget {
  /// The instrument, already carrying its live price (the detail page passes
  /// the live-merged copy), so the last candle can follow it.
  final Instrument instrument;

  /// Constructs an [InstrumentChart]. [instrument] must have a server `id`.
  const InstrumentChart({super.key, required this.instrument});

  @override
  ConsumerState<InstrumentChart> createState() => _InstrumentChartState();
}

class _InstrumentChartState extends ConsumerState<InstrumentChart> {
  /// The interval the user picked, or `null` for the default (5 minutes).
  String? _interval;

  /// How many candles the view is scrolled back from the newest.
  int _offset = 0;

  /// Index of the touched candle within the visible slice, or `null`.
  int? _selected;

  /// Whether the Day's Targets guide lines are drawn.
  bool _showLevels = true;

  /// Leftover drag distance (pixels) not yet worth a whole candle.
  double _dragRemainder = 0;

  /// Candles never get wider than this, so a handful of candles in the early
  /// morning does not turn into a few giant blocks.
  static const double _maxSlotWidth = 24;

  /// Height of the drawing area.
  static const double _chartHeight = 280;

  /// Picks the interval to show: the user's choice, else 5 minutes when the
  /// server offers it, else the first one it offers.
  String _activeInterval(List<String> intervals) {
    final chosen = _interval;
    if (chosen != null && intervals.contains(chosen)) return chosen;
    return intervals.contains('5minute') ? '5minute' : intervals.first;
  }

  /// Switches interval and returns the view to the newest candles.
  void _pick(String interval) {
    setState(() {
      _interval = interval;
      _offset = 0;
      _selected = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.instrument.id!;
    final config = ref.watch(chartConfigProvider(id)).valueOrNull;
    final intervals = (config ?? ChartConfig.standard).intervals;
    final interval = _activeInterval(intervals);
    final candles = ref.watch(candlesProvider((
      instrumentId: id,
      interval: interval,
    )));
    final targets = ref.watch(dayTargetsProvider(id)).valueOrNull;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _controls(intervals, interval, hasTargets: targets != null),
        const SizedBox(height: 8),
        candles.when(
          loading: () => _box(const CircularProgressIndicator()),
          error: (error, _) => _box(
            AppInlineMessage(
              message: _errorText(error),
              icon: Icons.cloud_off_rounded,
              onRetry: () => ref.invalidate(candlesProvider),
            ),
          ),
          data: (loaded) => _chart(loaded, interval, targets),
        ),
      ],
    );
  }

  /// The interval chips and the Levels switch.
  Widget _controls(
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

  /// A fixed-height box centring [child] while loading or on an error.
  Widget _box(Widget child) =>
      SizedBox(height: _chartHeight, child: Center(child: child));

  /// Readable text for a failed candle request.
  String _errorText(Object error) {
    if (error is ApiException) {
      return error.body['reason'] == 'segment_disabled'
          ? 'The chart is not available right now.'
          : error.message;
    }
    return 'Could not reach the server. Check your connection.';
  }

  /// The readout line plus the drawing area, for loaded candles.
  Widget _chart(List<Candle> loaded, String interval, DayTargets? targets) {
    if (loaded.isEmpty) {
      return _box(Text(
        'No chart data yet for this period.',
        style: Theme.of(context).textTheme.bodyMedium,
      ));
    }
    // The newest candle follows the live price.
    final live = widget.instrument.isStale ? null : widget.instrument.price;
    final candles = withLivePrice(loaded, live, interval, DateTime.now());
    final count = defaultVisibleCount(interval);
    final offset =
        _offset.clamp(0, math.max(0, candles.length - count)).toInt();
    final visible = visibleSlice(candles, count, offset);
    final selected =
        _selected != null && _selected! < visible.length ? _selected : null;
    final shown = visible[selected ?? visible.length - 1];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _readout(shown, interval, isSelection: selected != null),
        const SizedBox(height: 6),
        SizedBox(
          height: _chartHeight,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final plotWidth =
                  constraints.maxWidth - CandleChartPainter.axisWidth;
              final slot = math
                  .min(plotWidth / visible.length, _maxSlotWidth)
                  .toDouble();
              return GestureDetector(
                key: const ValueKey('candle-chart'),
                // Drag sideways to move back and forward in time.
                onHorizontalDragUpdate: (d) =>
                    _drag(d.delta.dx, slot, candles.length, count),
                onHorizontalDragEnd: (_) => _dragRemainder = 0,
                // Touch and hold to inspect one candle.
                onLongPressStart: (d) => _select(
                    d.localPosition.dx, plotWidth, slot, visible.length),
                onLongPressMoveUpdate: (d) => _select(
                    d.localPosition.dx, plotWidth, slot, visible.length),
                onLongPressEnd: (_) => setState(() => _selected = null),
                child: CustomPaint(
                  size: Size(constraints.maxWidth, _chartHeight),
                  painter: _painterFor(
                    visible,
                    interval,
                    slot,
                    selected,
                    live,
                    targets,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// Builds the painter with colours from the current theme.
  CandleChartPainter _painterFor(
    List<Candle> visible,
    String interval,
    double slot,
    int? selected,
    double? live,
    DayTargets? targets,
  ) {
    final scheme = Theme.of(context).colorScheme;
    return CandleChartPainter(
      candles: visible,
      intraday: isIntraday(interval),
      slotWidth: slot,
      selectedIndex: selected,
      lastPrice: _offset == 0 ? live : null,
      levels: _showLevels && targets != null ? _levelsFor(targets, scheme) : [],
      upColor: scheme.primary,
      downColor: scheme.error,
      gridColor: scheme.outlineVariant.withValues(alpha: 0.5),
      textColor: scheme.onSurfaceVariant,
    );
  }

  /// The seven Day's Targets lines: resistances red, supports green, pivot amber.
  List<ChartLevel> _levelsFor(DayTargets t, ColorScheme scheme) {
    final up = scheme.primary.withValues(alpha: 0.7);
    final down = scheme.error.withValues(alpha: 0.7);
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

  /// Scrolls the view: dragging right reveals older candles.
  void _drag(double dx, double slot, int total, int count) {
    _dragRemainder += dx;
    final shift = (_dragRemainder / slot).truncate();
    if (shift == 0) return;
    _dragRemainder -= shift * slot;
    final maxOffset = math.max(0, total - count);
    setState(() {
      _offset = (_offset + shift).clamp(0, maxOffset).toInt();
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

  /// "O 2690.10  H 2700.00  L 2673.40  C 2695.50 · Vol 46,406 · 09:15" for the
  /// touched candle, or for the newest one when nothing is touched.
  Widget _readout(Candle c, String interval, {required bool isSelection}) {
    final theme = Theme.of(context);
    final color = c.isUp ? theme.colorScheme.primary : theme.colorScheme.error;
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
    // Two deliberate lines (prices, then volume · time · hint) so a long date
    // never wraps in the middle.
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
          '${isSelection ? '' : '  ·  hold to inspect'}',
          style: muted,
        ),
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
