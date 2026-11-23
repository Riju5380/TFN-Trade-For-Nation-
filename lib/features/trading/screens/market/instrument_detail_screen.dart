import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/theme/trading_colors.dart';
import '../../../../core/widgets/tfn_app_bar.dart';
import '../../models/instrument_model.dart';
import '../../providers/price_feed_provider.dart';
import '../../providers/price_store_provider.dart';
import '../../providers/segments_provider.dart';
import '../../../wallet/providers/paper_wallet_provider.dart';
import '../../utils/futures_expiry.dart';
import '../../utils/order_block_reason.dart';
import 'instrument_chart_screen.dart';
import '../../widgets/bid_ask_row.dart';
import '../../widgets/day_targets_card.dart';
import '../../widgets/instrument_chart.dart';
import '../../widgets/order_sheet.dart';

/// Detailed view screen for a selected instrument (Futures, Options, or
/// Commodity — shared across all 3 segments per REQUIREMENTS.md §2).
///
/// Displays market metrics, a TradingView chart placeholder container, and
/// action buttons to launch the [OrderSheet] for Buy or Sell orders.
///
/// The Buy/Sell buttons open the order ticket only when [orderBlockReason]
/// says the share can be traded; otherwise they are disabled and the reason
/// (closed market, paused prices, not tradable…) is shown above them.
class InstrumentDetailScreen extends ConsumerWidget {
  /// The instrument being detailed.
  final Instrument instrument;

  /// Constructs an [InstrumentDetailScreen] widget.
  const InstrumentDetailScreen({
    super.key,
    required this.instrument,
  });

  /// The box shown instead of a chart for an instrument that has no server
  /// record yet (the mock futures, options and commodity rows).
  Widget _chartPlaceholder(ThemeData theme, ColorScheme colorScheme) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colorScheme.outlineVariant),
      ),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.show_chart_outlined,
                size: 48, color: colorScheme.primary),
            const SizedBox(height: 12),
            Text('Chart', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            Text(
              '(available once this market goes live)',
              style: theme.textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  /// "₹2718.20", or "—" for a value of 0 (a figure the server had not sent).
  static String _price(double value) =>
      value > 0 ? '₹${value.toStringAsFixed(2)}' : '—';

  /// Opens the [OrderSheet] bottom sheet for placing Buy or Sell orders.
  void _openOrderSheet(BuildContext context, bool isBuy) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (BuildContext context) {
        return OrderSheet(
          instrument: instrument,
          initialIsBuy: isBuy,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Make sure this share's market is streaming prices while the page is open.
    // The Market tab already watches the same feed (Riverpod shares one
    // subscription per segment), so this costs nothing there — but it keeps the
    // price live if the page is ever opened from somewhere else.
    if (instrument.id != null) {
      ref.watch(priceFeedProvider(instrument.segment.name));
    }
    // The live tick (if any) laid over the snapshot this page was opened with,
    // so the price, change, high and low move while the user watches. Only
    // THIS share's price is watched.
    final current = instrument.withLive(
      ref.watch(livePriceProvider(instrument.id)),
    );
    // Why Buy/Sell are blocked (null = allowed). Watching the segments means
    // the buttons react when the market opens/closes or prices pause; a live
    // tick also clears a "Prices paused" caused by a stale snapshot.
    final blockReason =
        orderBlockReason(current, ref.watch(segmentsProvider).info);
    final tradingEnabled = blockReason == null;
    // Gap losses after an automatic square-off can leave the cash balance below
    // zero: the account may then only CLOSE positions, so BUY (which would open
    // one) is blocked here and the server enforces the rest (PHASE_3 §6.6).
    final cashLocked =
        ref.watch(paperWalletProvider.select((s) => s.wallet?.isCashLocked)) ??
            false;
    final buyEnabled = tradingEnabled && !cashLocked;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPositive = current.isPositive;
    // Soft sage / clay instead of the brand green and red (see TradingColors).
    final trading = TradingColors.of(context);
    final changeColor = isPositive ? trading.gain : trading.loss;
    final changeSign = isPositive ? '+' : '';

    return Scaffold(
      appBar: TfnAppBar(pageTitle: instrument.symbol),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Symbol, name and a quiet market tag.
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            instrument.symbol,
                            style: theme.textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        _MarketTag(segment: instrument.segment),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      instrument.name,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 14),

                    // Price & Daily Change Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          // A stale or missing price shows "—", never a fake
                          // ₹0.00 or an old number presented as live.
                          current.isStale ? '—' : _price(current.price),
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // The move: an arrow AND a sign, so it reads without
                        // relying on colour alone.
                        if (!current.isStale)
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isPositive
                                    ? Icons.arrow_drop_up_rounded
                                    : Icons.arrow_drop_down_rounded,
                                color: changeColor,
                              ),
                              Text(
                                '$changeSign${current.changeAmount.toStringAsFixed(2)} ($changeSign${current.changePercent.toStringAsFixed(2)}%)',
                                style: theme.textTheme.titleSmall?.copyWith(
                                  color: changeColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures()
                                  ],
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                    // Best bid and ask (re-read every few seconds); only for
                    // instruments that exist on the server.
                    if (current.id != null)
                      BidAskRow(instrumentId: current.id!),
                    // A futures contract: expiry, lot size and the expiry-day
                    // note (new positions stop shortly before the close).
                    if (current.segment == MarketSegment.futures)
                      _ContractInfo(
                        instrument: current,
                        closeTime: ref
                            .watch(segmentsProvider)
                            .info
                            ?.byKey('futures')
                            ?.closeTime,
                      ),
                    const SizedBox(height: 20),

                    // Session High / Low / Prev Close metrics
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLowest,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatColumn('High', _price(current.high), theme),
                          _buildStatColumn('Low', _price(current.low), theme),
                          _buildStatColumn(
                              'Prev Close', _price(current.prevClose), theme),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Instruments that exist on the server get the live chart
                    // and the Day's Targets; the mock futures/options/commodity
                    // rows (no server id yet) keep a placeholder.
                    if (current.id != null) ...[
                      InstrumentChart(
                        instrument: current,
                        // The expand button opens the full-screen chart on the
                        // interval the user is looking at.
                        onOpenFullScreen: (interval) => context.push(
                          '/market/chart',
                          extra: ChartScreenArgs(
                            instrument: instrument,
                            interval: interval,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      DayTargetsCard(instrumentId: current.id!),
                    ] else
                      _chartPlaceholder(theme, colorScheme),
                  ],
                ),
              ),
            ),

            // Fixed Bottom Action Bar (Buy & Sell Buttons)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: theme.scaffoldBackgroundColor,
                border:
                    Border(top: BorderSide(color: colorScheme.outlineVariant)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // A null onPressed is how Flutter disables a button.
                  if (!tradingEnabled || cashLocked) ...[
                    Text(
                      blockReason ??
                          'Your account can only close positions until the '
                              'balance is positive.',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: buyEnabled
                              ? () => _openOrderSheet(context, true)
                              : null,
                          style: _tradeButtonStyle(trading.buy, trading.onBuy),
                          child: const Text('BUY'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: tradingEnabled
                              ? () => _openOrderSheet(context, false)
                              : null,
                          style:
                              _tradeButtonStyle(trading.sell, trading.onSell),
                          child: const Text('SELL'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Helper building a single statistic column (e.g. High / Low).
  Widget _buildStatColumn(String label, String value, ThemeData theme) {
    return Column(
      children: [
        Text(label, style: theme.textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleSmall
              ?.copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
        ),
      ],
    );
  }
}

/// A futures contract's facts under the price: expiry date, lot size, open
/// interest, and the expiry-day note once only closing orders are accepted.
///
/// Every figure is the server's (`expiry_date`, `lot_size`, `oi`); the note is a
/// heads-up built from the segment's close time (see [expiryDayNote]).
class _ContractInfo extends StatelessWidget {
  final Instrument instrument;

  /// The futures segment's close time (`HH:mm`), or `null` if unknown.
  final String? closeTime;

  const _ContractInfo({required this.instrument, this.closeTime});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final muted = theme.colorScheme.onSurfaceVariant;
    final oi = instrument.openInterest;
    final note = expiryDayNote(
      expiry: instrument.expiryDate,
      now: DateTime.now(),
      closeTime: closeTime,
    );
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Expiry ${expiryLabel(instrument.expiryDate)}  ·  '
            '1 lot = ${instrument.lotSize} units'
            '${oi == null ? '' : '  ·  OI $oi'}',
            style: theme.textTheme.bodySmall?.copyWith(color: muted),
          ),
          if (note != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                note,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: theme.colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}

/// The look of the BUY and SELL buttons: a soft filled button with rounded
/// corners and no shadow, in the muted trading colours ([TradingColors]). When
/// the button is disabled (`onPressed` null) Flutter greys it as usual.
ButtonStyle _tradeButtonStyle(Color background, Color foreground) {
  return ElevatedButton.styleFrom(
    backgroundColor: background,
    foregroundColor: foreground,
    elevation: 0,
    minimumSize: const Size.fromHeight(52),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    textStyle: const TextStyle(
      fontWeight: FontWeight.w700,
      letterSpacing: 0.8,
      fontSize: 15,
    ),
  );
}

/// A small outlined tag naming the market of an instrument (Equity, Futures…).
class _MarketTag extends StatelessWidget {
  final MarketSegment segment;

  const _MarketTag({required this.segment});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final label = switch (segment) {
      MarketSegment.equity => 'EQUITY',
      MarketSegment.futures => 'FUTURES',
      MarketSegment.options => 'OPTIONS',
      MarketSegment.commodity => 'COMMODITY',
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        border: Border.all(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: scheme.onSurfaceVariant,
              fontSize: 10,
              letterSpacing: 0.6,
            ),
      ),
    );
  }
}
