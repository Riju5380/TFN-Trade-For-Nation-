import 'package:flutter/material.dart';
import '../../../../core/theme/trading_colors.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../models/instrument_model.dart';
import '../../providers/price_feed_provider.dart';
import '../../providers/price_store_provider.dart';
import '../../widgets/instrument_chart.dart';

/// What the full-screen chart page needs to open (passed as the route's
/// `extra`): the instrument and the interval the user was looking at.
class ChartScreenArgs {
  /// The instrument to chart. Must have a server `id`.
  final Instrument instrument;

  /// The candle interval to start on (`5minute`, `15minute`, `day`), or `null`
  /// for 5 minutes.
  final String? interval;

  /// Constructs [ChartScreenArgs].
  const ChartScreenArgs({required this.instrument, this.interval});
}

/// A full-screen candlestick chart (docs/paper-trading/PHASE_1 §6.7, route
/// `/market/chart`), opened from the expand button on the detail page.
///
/// The same [InstrumentChart] as the detail page, but filling the screen, with
/// the live price in the top bar. It turns with the phone; the rotate button
/// forces landscape for phones with auto-rotate off, and the orientation is
/// restored when the page closes. Indicators chosen here are the same ones as
/// on the detail page (they share one setting).
class InstrumentChartScreen extends ConsumerStatefulWidget {
  /// What to chart.
  final ChartScreenArgs args;

  /// Constructs an [InstrumentChartScreen].
  const InstrumentChartScreen({super.key, required this.args});

  @override
  ConsumerState<InstrumentChartScreen> createState() =>
      _InstrumentChartScreenState();
}

class _InstrumentChartScreenState extends ConsumerState<InstrumentChartScreen> {
  /// Whether landscape is being forced by the rotate button.
  bool _forceLandscape = false;

  /// Flips between "follow the phone" and "force landscape".
  void _toggleOrientation() {
    setState(() => _forceLandscape = !_forceLandscape);
    SystemChrome.setPreferredOrientations(
      _forceLandscape
          ? const [
              DeviceOrientation.landscapeLeft,
              DeviceOrientation.landscapeRight,
            ]
          : const [],
    );
  }

  @override
  void dispose() {
    // Give the phone its freedom back if this page forced landscape.
    if (_forceLandscape) SystemChrome.setPreferredOrientations(const []);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instrument = widget.args.instrument;
    // Keep this share's market streaming while the page is open (shared with
    // the Market tab's subscription).
    ref.watch(priceFeedProvider(instrument.segment.name));
    final current = instrument.withLive(
      ref.watch(livePriceProvider(instrument.id)),
    );
    final theme = Theme.of(context);
    final trading = TradingColors.of(context);
    final changeColor = current.isPositive ? trading.gain : trading.loss;
    final sign = current.isPositive ? '+' : '';

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(instrument.symbol),
            const SizedBox(width: 12),
            if (!current.isStale) ...[
              Text(
                current.price.toStringAsFixed(2),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: changeColor,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$sign${current.changePercent.toStringAsFixed(2)}%',
                style:
                    theme.textTheme.labelMedium?.copyWith(color: changeColor),
              ),
            ],
          ],
        ),
        actions: [
          IconButton(
            tooltip: _forceLandscape ? 'Follow phone rotation' : 'Landscape',
            icon: Icon(
              _forceLandscape
                  ? Icons.screen_lock_landscape_rounded
                  : Icons.screen_rotation_rounded,
            ),
            onPressed: _toggleOrientation,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: InstrumentChart(
            instrument: current,
            initialInterval: widget.args.interval,
            fullScreen: true,
          ),
        ),
      ),
    );
  }
}
