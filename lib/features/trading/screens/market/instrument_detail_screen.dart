import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/widgets/tfn_app_bar.dart';
import '../../models/instrument_model.dart';
import '../../providers/segments_provider.dart';
import '../../utils/order_block_reason.dart';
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
    // Why Buy/Sell are blocked (null = allowed). Watching the segments means
    // the buttons react when the market opens/closes or prices pause.
    final blockReason =
        orderBlockReason(instrument, ref.watch(segmentsProvider).info);
    final tradingEnabled = blockReason == null;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isPositive = instrument.isPositive;
    final changeColor = isPositive ? colorScheme.primary : colorScheme.error;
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
                    // Symbol & Name Header
                    Text(
                      instrument.symbol,
                      style: theme.textTheme.headlineSmall?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()]),
                    ),
                    Text(
                      instrument.name,
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),

                    // Price & Daily Change Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '₹${instrument.price.toStringAsFixed(2)}',
                          style: theme.textTheme.headlineMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: changeColor,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: changeColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            '$changeSign${instrument.changeAmount.toStringAsFixed(2)} ($changeSign${instrument.changePercent.toStringAsFixed(2)}%)',
                            style: theme.textTheme.labelMedium
                                ?.copyWith(color: changeColor),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Session High / Low / Prev Close metrics
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildStatColumn('High',
                              '₹${instrument.high.toStringAsFixed(2)}', theme),
                          _buildStatColumn('Low',
                              '₹${instrument.low.toStringAsFixed(2)}', theme),
                          _buildStatColumn(
                              'Prev Close',
                              '₹${instrument.prevClose.toStringAsFixed(2)}',
                              theme),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Chart Placeholder Box (TradingView integration placeholder)
                    Container(
                      height: 260,
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.outlineVariant),
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.show_chart_outlined,
                              size: 48,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(height: 12),
                            Text('Chart', style: theme.textTheme.titleSmall),
                            const SizedBox(height: 4),
                            Text(
                              '(TradingView integration — Phase 5)',
                              style: theme.textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ),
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
                  if (!tradingEnabled) ...[
                    Text(
                      blockReason ?? '',
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: tradingEnabled
                              ? () => _openOrderSheet(context, true)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.primary,
                            foregroundColor: colorScheme.onPrimary,
                          ),
                          child: const Text('BUY'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: tradingEnabled
                              ? () => _openOrderSheet(context, false)
                              : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: colorScheme.error,
                            foregroundColor: colorScheme.onError,
                          ),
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
