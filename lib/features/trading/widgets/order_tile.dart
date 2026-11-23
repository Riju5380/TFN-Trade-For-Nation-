import 'package:flutter/material.dart';
import '../../../core/theme/trading_colors.dart';
import '../models/order_rejection.dart';
import '../models/paper_order_model.dart';
import '../utils/money_format.dart';
import '../utils/trade_format.dart';

/// One row of the order book: what was ordered, at what price, and where it
/// stands (docs/paper-trading/PHASE_2 §6.5).
///
/// Display only. A pending order gets a Cancel button when [onCancel] is
/// given; a rejected one shows the reason in plain words; a system order
/// (quarter end, auto square-off…) shows a badge so the user is not surprised.
class OrderTile extends StatelessWidget {
  /// The order to show.
  final PaperOrder order;

  /// Called when Cancel is tapped. `null` hides the button.
  final VoidCallback? onCancel;

  /// Constructs an [OrderTile].
  const OrderTile({super.key, required this.order, this.onCancel});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isBuy = order.side == OrderSide.buy;
    final trading = TradingColors.of(context);
    final sideColor = isBuy ? trading.buy : trading.sell;
    final badge = systemSourceLabel(order.source);
    final price = order.isExecuted
        ? formatMoney(order.executedPrice)
        : (order.limitPrice != null
            ? formatMoney(double.tryParse(order.limitPrice!))
            : 'Market');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: scheme.outlineVariant.withValues(alpha: 0.6),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _Chip(label: isBuy ? 'BUY' : 'SELL', color: sideColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  order.symbol,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _Chip(
                label: orderStatusLabel(order.status),
                color: orderStatusColor(order.status, scheme),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${order.quantity} × ${order.orderType.name.toUpperCase()}',
                style: theme.textTheme.bodyMedium,
              ),
              Text(
                price,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          if (order.isPending && order.blockedAmount > 0)
            _note(
              '${formatMoney(order.blockedAmount)} held until it fills or is '
              'cancelled',
              theme,
            ),
          if (order.status == 'rejected')
            _note(
              OrderRejection.messageForReason(order.rejectionReason),
              theme,
              color: scheme.error,
            ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatDateTime(order.createdAt),
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
              if (badge != null) _Chip(label: badge, color: scheme.secondary),
            ],
          ),
          if (onCancel != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton(
                onPressed: onCancel,
                child: const Text('Cancel'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// A small explanatory line under the main row.
  Widget _note(String text, ThemeData theme, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Text(
        text,
        style: theme.textTheme.bodySmall?.copyWith(
          color: color ?? theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// A small rounded label (BUY, status, source badge).
class _Chip extends StatelessWidget {
  final String label;
  final Color color;

  const _Chip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: Theme.of(context)
            .textTheme
            .labelSmall
            ?.copyWith(color: color, fontWeight: FontWeight.w600),
      ),
    );
  }
}
