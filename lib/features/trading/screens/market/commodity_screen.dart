import '../../../shell/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/market_instruments_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../utils/instrument_search.dart';
import '../../widgets/instrument_list_item.dart';

/// Commodity segment tab inside the Market screen (REQUIREMENTS.md §2b).
///
/// Lists mock MCX commodity contracts (Gold, Silver, Crude Oil, etc.),
/// filtered by the Market tab's shared search bar. Tapping a contract
/// navigates to its detail screen.
class CommodityScreen extends ConsumerWidget {
  /// Constructs a [CommodityScreen] widget.
  const CommodityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allCommodities = ref.watch(commodityInstrumentsProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final commodities = filterInstrumentsBySearch(allCommodities, searchQuery);

    if (commodities.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text('No commodities match "$searchQuery".',
              textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, floatingNavClearance),
      itemCount: commodities.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final instrument = commodities[index];
        return InstrumentListItem(
          instrument: instrument,
          onTap: () => context.push('/market/detail', extra: instrument),
        );
      },
    );
  }
}
