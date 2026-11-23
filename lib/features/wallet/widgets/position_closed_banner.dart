import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../trading/providers/position_closed_provider.dart';
import '../../trading/utils/money_format.dart';

/// The persistent notice shown when the SYSTEM closed a position for the user —
/// an automatic square-off (losses reached the margin limit) or an expiry
/// settlement (docs/paper-trading PHASE_3 §6.5).
///
/// It stays until dismissed, so a user who was looking away still sees it. With
/// several notices the newest is shown with a "+N more" count; "View trades"
/// opens the trades list (where each system trade is badged) and "Dismiss"
/// clears them all. Draws nothing when there is nothing to tell.
class PositionClosedBanner extends ConsumerWidget {
  /// Constructs a [PositionClosedBanner].
  const PositionClosedBanner({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notices = ref.watch(positionClosedProvider);
    if (notices.isEmpty) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final notice = notices.first;
    final price = notice.price;
    final pnl = notice.realizedPnl;
    final more = notices.length - 1;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 0),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
      decoration: BoxDecoration(
        color: scheme.errorContainer,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.shield_outlined, size: 20, color: scheme.error),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  more > 0 ? '${notice.title}  (+$more more)' : notice.title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            notice.message,
            style: theme.textTheme.bodySmall
                ?.copyWith(color: scheme.onErrorContainer),
          ),
          const SizedBox(height: 4),
          Text(
            '${notice.symbol}  ·  ${notice.quantity} contracts'
            '${price == null ? '' : ' at ${formatMoney(price)}'}'
            '  ·  P&L ${formatMoney(pnl, signed: true)}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onErrorContainer,
              fontWeight: FontWeight.w600,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => context.push('/portfolio/trades'),
                child: const Text('View trades'),
              ),
              TextButton(
                onPressed: () =>
                    ref.read(positionClosedProvider.notifier).dismiss(),
                child: const Text('Dismiss'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
