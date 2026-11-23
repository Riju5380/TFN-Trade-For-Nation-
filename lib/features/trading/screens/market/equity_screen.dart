import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/app_inline_message.dart';
import '../../providers/live_instruments_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../widgets/instrument_list_item.dart';

/// Equity segment tab inside the Market screen.
///
/// Lists real NSE shares from `GET /paper-trading/instruments?segment=equity`,
/// narrowed by the Market tab's shared search bar (the search runs on the
/// server, after a short typing pause). Tapping a share opens its detail
/// screen, where Buy/Sell open the order ticket.
///
/// States: loading → spinner; failed → message with Retry; empty → "No shares
/// match"; a `segment_disabled` answer shows a calm "not available" note (the
/// tab disappears once the segments are refreshed — no error toast).
class EquityScreen extends ConsumerWidget {
  /// Constructs an [EquityScreen] widget.
  const EquityScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The debounced text: the server is asked once the user pauses typing.
    final searchQuery = ref.watch(debouncedMarketSearchProvider);
    final key = (segment: 'equity', query: searchQuery);
    final instruments = ref.watch(liveInstrumentsProvider(key));

    return instruments.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) {
        final disabled = error is ApiException &&
            error.statusCode == 403 &&
            error.body['reason'] == 'segment_disabled';
        return AppInlineMessage(
          message: disabled
              ? 'Equity is not available right now.'
              : (error is ApiException
                  ? error.message
                  : 'Could not reach the server. Check your connection.'),
          icon: disabled ? Icons.block_rounded : Icons.cloud_off_rounded,
          onRetry:
              disabled ? null : () => ref.invalidate(liveInstrumentsProvider),
        );
      },
      data: (equities) {
        if (equities.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                searchQuery.trim().isEmpty
                    ? 'No shares available.'
                    : 'No shares match "$searchQuery".',
                textAlign: TextAlign.center,
              ),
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
      },
    );
  }
}
