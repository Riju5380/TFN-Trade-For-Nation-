import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_inline_message.dart';
import '../../../shell/widgets/bottom_nav_bar.dart';
import '../../models/instrument_model.dart';
import '../../providers/market_search_provider.dart';
import '../../providers/paged_instruments_provider.dart';
import '../../widgets/instrument_list_item.dart';
import '../../widgets/paged_list_view.dart';

/// Equity segment tab inside the Market screen.
///
/// Lists real NSE shares from `GET /paper-trading/instruments?segment=equity`,
/// narrowed by the Market tab's shared search bar (the search runs on the
/// server, after a short typing pause). Tapping a share opens its detail
/// screen, where Buy/Sell open the order ticket.
///
/// The server sends 100 shares per page and there are many more than that, so
/// the list loads the next page as the user nears the bottom. States: loading →
/// spinner; failed → message with Retry; empty → "No shares match".
class EquityScreen extends ConsumerWidget {
  /// Constructs an [EquityScreen] widget.
  const EquityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The debounced text: the server is asked once the user pauses typing.
    final searchQuery = ref.watch(debouncedMarketSearchProvider);
    final provider =
        pagedInstrumentsProvider((segment: 'equity', query: searchQuery));
    final state = ref.watch(provider);
    final notifier = ref.read(provider.notifier);

    // A switched-off segment: a calm note, nothing to retry (the tab itself
    // disappears once the segments are refreshed).
    if (state.items.isEmpty && state.error == segmentUnavailableMessage) {
      return const AppInlineMessage(
        message: 'Equity is not available right now.',
        icon: Icons.block_rounded,
      );
    }

    return PagedListView<Instrument>(
      state: state,
      onRefresh: notifier.refresh,
      onLoadMore: notifier.loadMore,
      // Big bottom padding: the last share must scroll clear of the floating
      // nav bar, or it cannot be tapped.
      padding: const EdgeInsets.fromLTRB(12, 8, 12, floatingNavClearance),
      rowGap: 8,
      empty: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(
            searchQuery.trim().isEmpty
                ? 'No shares available.'
                : 'No shares match "$searchQuery".',
            textAlign: TextAlign.center,
          ),
        ),
      ),
      itemBuilder: (context, instrument) => InstrumentListItem(
        instrument: instrument,
        onTap: () => context.push('/market/detail', extra: instrument),
      ),
    );
  }
}
