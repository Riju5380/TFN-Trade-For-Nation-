import '../../../shell/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../mock_data/ipo_listings.dart';
import '../../models/ipo_model.dart';
import '../../providers/market_search_provider.dart';
import '../../widgets/ipo_apply_sheet.dart';
import '../../widgets/ipo_card.dart';

/// IPOs sub-tab inside the Market screen (REQUIREMENTS.md §2a, §2b).
///
/// Lists mock IPOs across every status, filtered by the Market tab's shared
/// search bar (matches company name). Tapping "Apply" on an open IPO opens
/// [IpoApplySheet]. Unlike Futures/Options/Commodity, IPOs don't use the
/// shared Buy/Sell order engine — applying is a separate flow.
class IpoScreen extends ConsumerWidget {
  /// Constructs an [IpoScreen] widget.
  const IpoScreen({super.key});

  /// Opens the [IpoApplySheet] bottom sheet for the given [ipo].
  void _openApplySheet(BuildContext context, IpoListing ipo) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => IpoApplySheet(ipo: ipo),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery = ref.watch(marketSearchQueryProvider);
    final ipos = searchQuery.trim().isEmpty
        ? mockIpoListings
        : mockIpoListings
            .where((ipo) => ipo.companyName
                .toLowerCase()
                .contains(searchQuery.toLowerCase()))
            .toList();

    if (ipos.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text('No IPOs match "$searchQuery".',
              textAlign: TextAlign.center),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, floatingNavClearance),
      itemCount: ipos.length,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final ipo = ipos[index];
        return IpoCard(
          ipo: ipo,
          onApply: () => _openApplySheet(context, ipo),
        );
      },
    );
  }
}
