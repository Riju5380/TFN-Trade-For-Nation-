import '../../../shell/widgets/bottom_nav_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/widgets/app_inline_message.dart';
import '../../models/instrument_model.dart';
import '../../providers/market_search_provider.dart';
import '../../providers/segments_provider.dart';
import '../../providers/watchlist_provider.dart';
import '../../utils/instrument_search.dart';
import '../../widgets/instrument_list_item.dart';

/// Watchlist tab inside the Market screen (docs/paper-trading/PHASE_1 §6.8).
///
/// Shows the instruments the user starred, loaded from the server
/// (`GET /paper-trading/watchlist`) and narrowed by the Market tab's shared
/// search bar (a client-side filter — the list is small and not paginated).
/// Pull down to refresh. Tapping a row opens the instrument's detail screen.
///
/// States: loading → spinner; failed → message with Retry; empty → a hint to
/// tap a star; an item whose segment the admin has switched off stays listed
/// and shows "Segment closed" instead of a price.
class WatchlistScreen extends ConsumerWidget {
  /// Constructs a [WatchlistScreen] widget.
  const WatchlistScreen({super.key});

  /// "Segment closed" when [instrument]'s market is switched off on the
  /// server, else `null` (show the normal price).
  String? _statusFor(Instrument instrument, WidgetRef ref) {
    final info = ref.watch(segmentsProvider).info;
    final segment = info?.byKey(instrument.segment.name);
    return segment != null && !segment.enabled ? 'Segment closed' : null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(watchlistProvider);
    final notifier = ref.read(watchlistProvider.notifier);
    final searchQuery = ref.watch(marketSearchQueryProvider);

    // Nothing to show yet: the first load is still running, or it failed.
    final firstLoadFailed = state.items.isEmpty && state.error != null;
    if (!state.hasLoaded || firstLoadFailed) {
      if (state.error != null) {
        return AppInlineMessage(
          message: state.error!,
          icon: Icons.cloud_off_rounded,
          onRetry: notifier.load,
        );
      }
      return const Center(child: CircularProgressIndicator());
    }

    final starred = [for (final item in state.items) item.instrument];
    final filtered = filterInstrumentsBySearch(starred, searchQuery);

    // A scrollable child is needed even for the empty message, so that
    // pull-to-refresh works on an empty watchlist too.
    return RefreshIndicator(
      onRefresh: notifier.load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 8, 12, floatingNavClearance),
        children: [
          if (state.error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                state.error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          if (filtered.isEmpty)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                starred.isEmpty
                    ? 'Your watchlist is empty — tap the star on any share to '
                        'add it here.'
                    : 'No watchlisted instruments match "$searchQuery".',
                textAlign: TextAlign.center,
              ),
            )
          else
            for (final instrument in filtered)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: InstrumentListItem(
                  instrument: instrument,
                  statusLabel: _statusFor(instrument, ref),
                  onTap: () =>
                      context.push('/market/detail', extra: instrument),
                ),
              ),
        ],
      ),
    );
  }
}
