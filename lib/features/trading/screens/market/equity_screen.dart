import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/market_instruments_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../utils/instrument_search.dart';
import '../../widgets/instrument_list_item.dart';

/// Equity segment tab inside the Market screen (back in scope 2026-11-21).
///
/// Lists mock NSE shares, filtered by the Market tab's shared search bar.
/// Tapping a share opens its detail screen. Like the other segment tabs it
/// runs on mock data until the real instruments API is connected.
class EquityScreen extends ConsumerWidget {
  /// Constructs an [EquityScreen] widget.
  const EquityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allEquities = ref.watch(equityInstrumentsProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final equities = filterInstrumentsBySearch(allEquities, searchQuery);

    if (equities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text('No shares match "$searchQuery".',
              textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
      itemCount: equities.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final instrument = equities[index];
        return InstrumentListItem(
          instrument: instrument,
          onTap: () => context.push('/market/detail', extra: instrument),
        );
      },
    );
  }
}
