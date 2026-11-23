import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/instrument_model.dart';
import '../providers/watchlist_provider.dart';

/// Short badge label shown on each [InstrumentListItem] card per segment.
extension _SegmentLabel on MarketSegment {
  String get label {
    switch (this) {
      case MarketSegment.equity:
        return 'EQ';
      case MarketSegment.futures:
        return 'FUT';
      case MarketSegment.options:
        return 'OPT';
      case MarketSegment.commodity:
        return 'COM';
    }
  }
}

/// Reusable card row showing one [Instrument]'s symbol, name, segment badge,
/// price, and daily change — with a star toggle to add/remove it from the
/// watchlist.
///
/// Used by the Watchlist, Futures, Options, and Commodity tabs so this card
/// layout isn't duplicated 4 times (see REQUIREMENTS.md §2b).
class InstrumentListItem extends ConsumerWidget {
  /// The instrument this card represents.
  final Instrument instrument;

  /// Called when the card (outside the star button) is tapped — normally
  /// navigates to the instrument's detail screen.
  final VoidCallback onTap;

  /// Constructs an [InstrumentListItem] widget.
  const InstrumentListItem({
    super.key,
    required this.instrument,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isWatchlisted =
        ref.watch(watchlistProvider).contains(instrument.symbol);
    final isPositive = instrument.isPositive;
    final changeColor = isPositive ? colorScheme.primary : colorScheme.error;
    final changeSign = isPositive ? '+' : '';

    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 10, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              IconButton(
                icon: Icon(
                  isWatchlisted
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: isWatchlisted
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
                tooltip: isWatchlisted
                    ? 'Remove from watchlist'
                    : 'Add to watchlist',
                visualDensity: VisualDensity.compact,
                onPressed: () => ref
                    .read(watchlistProvider.notifier)
                    .toggle(instrument.symbol),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            instrument.symbol,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures()
                              ],
                              fontWeight: FontWeight.w700,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            instrument.segment.label,
                            style: theme.textTheme.labelSmall
                                ?.copyWith(color: colorScheme.primary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      instrument.name,
                      style: theme.textTheme.bodySmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // A stale/missing live price shows "—", never a fake ₹0.00.
                  Text(
                    instrument.isStale
                        ? '—'
                        : '₹${instrument.price.toStringAsFixed(2)}',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  if (!instrument.isStale)
                    Text(
                      '$changeSign${instrument.changeAmount.toStringAsFixed(2)} ($changeSign${instrument.changePercent.toStringAsFixed(2)}%)',
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: changeColor),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
