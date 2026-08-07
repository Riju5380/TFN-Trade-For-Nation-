import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/market_instruments_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../utils/instrument_search.dart';
import '../../widgets/instrument_list_item.dart';

/// Watchlist segment tab inside the Market screen (REQUIREMENTS.md §2b).
///
/// Shows instruments the user has starred across the Futures, Options, and
/// Commodity segments, filtered by the Market tab's shared search bar.
/// Tapping a starred instrument navigates to its detail screen.
class WatchlistScreen extends ConsumerWidget {
  /// Constructs a [WatchlistScreen] widget.
  const WatchlistScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final watchlistedSymbols = ref.watch(watchlistProvider);
    final allInstruments = ref.watch(allInstrumentsProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);

    final watchlisted = allInstruments
        .where((instrument) => watchlistedSymbols.contains(instrument.symbol))
        .toList();
    final filtered = filterInstrumentsBySearch(watchlisted, searchQuery);

    if (filtered.isEmpty) {
      final message = watchlisted.isEmpty
          ? 'Your watchlist is empty — tap the star on any instrument to add it here.'
          : 'No watchlisted instruments match "$searchQuery".';
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(message, textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      itemCount: filtered.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final instrument = filtered[index];
        return InstrumentListItem(
          instrument: instrument,
          onTap: () => context.push('/market/detail', extra: instrument),
        );
      },
    );
  }
}
