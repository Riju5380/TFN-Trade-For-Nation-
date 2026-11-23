import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/trading_colors.dart';
import '../../../core/widgets/app_messenger.dart';
import '../models/instrument_model.dart';
import '../providers/price_store_provider.dart';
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

/// Reusable flat row showing one [Instrument]'s symbol, name, segment badge,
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

  /// Text shown in place of the price and change, for example "Segment
  /// closed" for a watchlist item whose market the admin has switched off.
  /// `null` shows the normal price.
  final String? statusLabel;

  /// Constructs an [InstrumentListItem] widget.
  const InstrumentListItem({
    super.key,
    required this.instrument,
    required this.onTap,
    this.statusLabel,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The live tick (if any) laid over the price this row was loaded with, so
    // the number moves as the market does. Only THIS instrument's price is
    // watched, so other shares ticking do not rebuild this row.
    final shown = instrument.withLive(
      ref.watch(livePriceProvider(instrument.id)),
    );
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final trading = TradingColors.of(context);
    // The star follows the server's watchlist, by instrument id. Watching only
    // this one yes/no keeps the row from rebuilding when other items change.
    final isWatchlisted = ref.watch(
      watchlistProvider.select((state) => state.contains(instrument.id)),
    );
    final isPositive = shown.isPositive;
    final changeColor = isPositive ? trading.gain : trading.loss;
    final changeSign = isPositive ? '+' : '';
    const figures = [FontFeature.tabularFigures()];

    // A flat row with a hairline under it (the way a broker's watchlist is
    // drawn), not a bordered card: dozens of cards in a list are heavy.
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(4, 10, 16, 10),
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(
                color: colorScheme.outlineVariant.withValues(alpha: 0.7),
              ),
            ),
          ),
          child: Row(
            children: [
              // Only instruments that exist on the server can be starred; the
              // mock options/commodity rows have no id yet.
              if (instrument.id == null)
                const SizedBox(width: 12)
              else
                IconButton(
                  icon: Icon(
                    isWatchlisted
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    size: 22,
                    color: isWatchlisted
                        ? colorScheme.secondary
                        : colorScheme.outline,
                  ),
                  tooltip: isWatchlisted
                      ? 'Remove from watchlist'
                      : 'Add to watchlist',
                  visualDensity: VisualDensity.compact,
                  onPressed: () async {
                    // The star flips at once; if the server refuses (list
                    // full, offline) it flips back and we say why.
                    final problem = await ref
                        .read(watchlistProvider.notifier)
                        .toggle(instrument);
                    if (problem != null) showAppMessage(problem);
                  },
                ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            instrument.symbol,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontFeatures: figures,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.2,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        // A quiet outlined tag: which market this is.
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 5, vertical: 1),
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: colorScheme.outlineVariant,
                            ),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            instrument.segment.label,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colorScheme.onSurfaceVariant,
                              fontSize: 10,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      instrument.name,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  // A status such as "Segment closed" replaces the price; a
                  // stale/missing live price shows "—", never a fake ₹0.00.
                  Text(
                    statusLabel ??
                        (shown.isStale
                            ? '—'
                            : '₹${shown.price.toStringAsFixed(2)}'),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontFeatures: figures,
                      fontWeight: FontWeight.w600,
                      color: statusLabel == null
                          ? colorScheme.onSurface
                          : colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 3),
                  if (statusLabel == null && !shown.isStale)
                    Text(
                      '$changeSign${shown.changeAmount.toStringAsFixed(2)} ($changeSign${shown.changePercent.toStringAsFixed(2)}%)',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: changeColor,
                        fontFeatures: figures,
                      ),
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
