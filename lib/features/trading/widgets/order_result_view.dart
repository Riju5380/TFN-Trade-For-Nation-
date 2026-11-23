import 'package:flutter/material.dart';
import '../models/order_result_model.dart';
import '../models/paper_order_model.dart';
import '../utils/money_format.dart';

/// What the order ticket shows after the server accepted the order
/// (docs/paper-trading/PHASE_2 §6.4).
///
/// Three outcomes, all from the server's answer (nothing is computed here):
///  - **executed** — fill price, charges, cash effect and any realised P&L;
///  - **pending** — a limit order waiting for its price, with the held money
///    and a Cancel button;
///  - **cancelled** — shown after the user cancels a pending order.
class OrderResultView extends StatelessWidget {
  /// The server's answer to place (or cancel).
  final OrderResult result;

  /// True while a cancel request is running (disables the Cancel button).
  final bool isCancelling;

  /// A readable problem from the last cancel attempt, or `null`.
  final String? error;

  /// Called when the user taps Cancel on a pending order.
  final VoidCallback onCancel;

  /// Called when the user taps Done.
  final VoidCallback onDone;

  /// Constructs an [OrderResultView].
  const OrderResultView({
    super.key,
    required this.result,
    required this.isCancelling,
    required this.onCancel,
    required this.onDone,
    this.error,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final order = result.order;
    final trade = result.trade;
    final side = order.side == OrderSide.buy ? 'Buy' : 'Sell';

    final (IconData icon, Color color, String title) = switch (order.status) {
      'executed' => (
          Icons.check_circle_rounded,
          theme.colorScheme.primary,
          '$side order executed'
        ),
      'pending' => (
          Icons.schedule_rounded,
          theme.colorScheme.tertiary,
          'Order placed — waiting for ₹${order.limitPrice}'
        ),
      'cancelled' => (
          Icons.cancel_rounded,
          theme.colorScheme.onSurfaceVariant,
          'Order cancelled'
        ),
      'rejected' => (
          Icons.error_rounded,
          theme.colorScheme.error,
          'Order rejected'
        ),
      _ => (
          Icons.info_rounded,
          theme.colorScheme.onSurfaceVariant,
          'Order ${order.status}'
        ),
    };

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(icon, size: 48, color: color),
        const SizedBox(height: 8),
        Text(title,
            textAlign: TextAlign.center, style: theme.textTheme.titleMedium),
        const SizedBox(height: 4),
        Text(
          '${order.quantity} × ${order.symbol}',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        _detail('Order type', order.orderType.name.toUpperCase(), theme),
        if (order.isExecuted) ...[
          _detail('Executed price', formatMoney(order.executedPrice), theme),
          if (trade != null) ...[
            _detail('Charges', formatMoney(trade.charges), theme),
            _detail('Cash effect', formatMoney(trade.cashEffect, signed: true),
                theme),
            if (trade.realizedPnl != null)
              _detail('Profit / loss',
                  formatMoney(trade.realizedPnl, signed: true), theme),
          ],
        ],
        if (order.isPending)
          _detail('Money held', formatMoney(order.blockedAmount), theme),
        _detail('Available balance',
            formatMoney(result.wallet.availableBalance), theme),
        if (error != null) ...[
          const SizedBox(height: 8),
          Text(error!,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.error)),
        ],
        const SizedBox(height: 20),
        if (order.isPending) ...[
          OutlinedButton(
            onPressed: isCancelling ? null : onCancel,
            child: isCancelling
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2))
                : const Text('Cancel order'),
          ),
          const SizedBox(height: 8),
        ],
        FilledButton(onPressed: onDone, child: const Text('Done')),
      ],
    );
  }

  /// One label/value line of the result.
  Widget _detail(String label, String value, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: theme.textTheme.bodyMedium),
          Text(
            value,
            style: theme.textTheme.bodyMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
