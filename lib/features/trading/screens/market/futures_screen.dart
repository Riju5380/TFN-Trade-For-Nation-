import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/network/api_exception.dart';
import '../../../../core/widgets/app_inline_message.dart';
import '../../../shell/widgets/bottom_nav_bar.dart';
import '../../models/underlying_model.dart';
import '../../providers/futures_provider.dart';
import '../../providers/market_search_provider.dart';
import '../../utils/futures_expiry.dart';

/// Futures segment tab inside the Market screen (docs/paper-trading PHASE_3
/// §6.1): the first level of browsing — the list of underlyings (NIFTY,
/// RELIANCE…). Tapping one opens its expiry dates and contracts
/// (`FuturesContractsScreen`).
///
/// The Market tab's search bar narrows the list by name (done here, on the
/// already-loaded list: there are not many underlyings).
///
/// States: loading → spinner; failed → message with Retry; none → "No futures
/// available"; a `segment_disabled` answer → a calm "not available" note.
class FuturesScreen extends ConsumerWidget {
  /// Constructs a [FuturesScreen] widget.
  const FuturesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final searchQuery =
        ref.watch(marketSearchQueryProvider).trim().toUpperCase();
    final underlyings = ref.watch(underlyingsProvider('futures'));

    return underlyings.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (error, _) {
        final disabled = error is ApiException &&
            error.statusCode == 403 &&
            error.body['reason'] == 'segment_disabled';
        return AppInlineMessage(
          message: disabled
              ? 'Futures are not available right now.'
              : (error is ApiException
                  ? error.message
                  : 'Could not reach the server. Check your connection.'),
          icon: disabled ? Icons.block_rounded : Icons.cloud_off_rounded,
          onRetry: disabled
              ? null
              : () => ref.invalidate(underlyingsProvider('futures')),
        );
      },
      data: (all) {
        final shown = searchQuery.isEmpty
            ? all
            : all
                .where((u) => u.name.toUpperCase().contains(searchQuery))
                .toList();
        if (shown.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Text(
                all.isEmpty
                    ? 'No futures available.'
                    : 'No futures match "$searchQuery".',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            ref.invalidate(underlyingsProvider('futures'));
            await ref.read(underlyingsProvider('futures').future);
          },
          child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(4, 4, 4, floatingNavClearance),
            itemCount: shown.length,
            separatorBuilder: (context, index) => const SizedBox.shrink(),
            itemBuilder: (context, index) => _UnderlyingTile(
              underlying: shown[index],
              onTap: () => context.push('/market/futures/${shown[index].id}'),
            ),
          ),
        );
      },
    );
  }
}

/// One underlying row: its name, Index/Stock tag and the nearest expiry.
class _UnderlyingTile extends StatelessWidget {
  final Underlying underlying;
  final VoidCallback onTap;

  const _UnderlyingTile({required this.underlying, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final count = underlying.futuresExpiries.length;
    final next = count == 0
        ? 'No contracts'
        : 'Next expiry ${expiryShortLabel(underlying.futuresExpiries.first)}'
            '  ·  $count ${count == 1 ? 'expiry' : 'expiries'}';
    return Material(
      color: theme.cardColor,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border:
                Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      underlying.name,
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      next,
                      style: theme.textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  border: Border.all(color: scheme.outlineVariant),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  underlying.isIndex ? 'INDEX' : 'STOCK',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: scheme.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
