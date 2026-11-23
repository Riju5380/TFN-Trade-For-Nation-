import '../../../shell/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../providers/market_instruments_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../utils/instrument_search.dart';
import '../../widgets/instrument_list_item.dart';

/// Options segment tab inside the Market screen (REQUIREMENTS.md §2b).
///
/// Lists mock Call/Put options contracts, filtered by the Market tab's
/// shared search bar. Tapping a contract navigates to its detail screen.
/// A full option-chain view (strike ladder, Call/Put filter, expiry
/// selector — PAPER_TRADING_FEATURES.md §6) is a later pass; this is a flat
/// contract list for now.
class OptionsScreen extends ConsumerWidget {
  /// Constructs an [OptionsScreen] widget.
  const OptionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allOptions = ref.watch(optionsInstrumentsProvider);
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final options = filterInstrumentsBySearch(allOptions, searchQuery);

    if (options.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text('No options contracts match "$searchQuery".',
              textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, floatingNavClearance),
      itemCount: options.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final instrument = options[index];
        return InstrumentListItem(
          instrument: instrument,
          onTap: () => context.push('/market/detail', extra: instrument),
        );
      },
    );
  }
}
