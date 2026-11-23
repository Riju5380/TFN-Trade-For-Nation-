import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/chart_provider.dart';
import '../utils/money_format.dart';

/// The best bid and best ask under an instrument's price: what a buyer is
/// offering, what a seller is asking, and the gap between them.
///
/// They come from the instrument detail, which the app re-reads every few
/// seconds while the page is open (see `instrumentDetailRefresh`) — bid and ask
/// have no realtime channel. The row is hidden until the detail has loaded, and
/// for instruments with no order book (indices) where both are `null`.
class BidAskRow extends ConsumerWidget {
  /// The instrument to show bid and ask for.
  final int instrumentId;

  /// Constructs a [BidAskRow].
  const BidAskRow({super.key, required this.instrumentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final detail =
        ref.watch(instrumentDetailProvider(instrumentId)).valueOrNull;
    if (detail == null || (detail.bid == null && detail.ask == null)) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final trading = TradingColors.of(context);

    Widget cell(String label, String value, Color color) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          cell('Bid', formatMoney(detail.bid), trading.gain),
          cell('Ask', formatMoney(detail.ask), trading.loss),
          cell('Spread', formatMoney(detail.spread), scheme.onSurface),
        ],
      ),
    );
  }
}
