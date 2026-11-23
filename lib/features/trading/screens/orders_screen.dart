import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/widgets/tfn_app_bar.dart';
import '../../../core/widgets/tfn_empty_state.dart';
import '../models/paper_order_model.dart';
import '../providers/orders_provider.dart';
import '../widgets/order_tile.dart';
import '../widgets/paged_list_view.dart';

/// The order book: every order the user placed (and the ones the system
/// placed for them), split into Pending · Executed · Cancelled · Rejected ·
/// Expired tabs (docs/paper-trading/PHASE_2 §6.5).
///
/// Each tab is its own server-paged list. Pending orders can be cancelled.
/// Reached from the Market header's "Orders" button.
class OrdersScreen extends StatelessWidget {
  /// Which tab to open first (a status from [orderStatuses]).
  final String initialStatus;

  /// Constructs an [OrdersScreen].
  const OrdersScreen({super.key, this.initialStatus = 'pending'});

  @override
  Widget build(BuildContext context) {
    final start = orderStatuses.indexOf(initialStatus);
    return DefaultTabController(
      length: orderStatuses.length,
      initialIndex: start < 0 ? 0 : start,
      child: Scaffold(
        appBar: const TfnAppBar(pageTitle: 'Orders'),
        body: Column(
          children: [
            TabBar(
              isScrollable: true,
              tabAlignment: TabAlignment.start,
              tabs: [
                for (final status in orderStatuses)
                  Tab(text: _tabLabel(status)),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [
                  for (final status in orderStatuses)
                    _OrdersTab(status: status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "pending" → "Pending".
  static String _tabLabel(String status) =>
      status[0].toUpperCase() + status.substring(1);
}

/// One status tab: the paged list, with Cancel on pending rows.
class _OrdersTab extends ConsumerWidget {
  final String status;

  const _OrdersTab({required this.status});

  /// Asks for confirmation, cancels, and tells the user what happened.
  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    PaperOrder order,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel this order?'),
        content: Text(
          '${order.side.name.toUpperCase()} ${order.quantity} × '
          '${order.symbol}. The money held for it will be released.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final notifier = ref.read(ordersProvider(status).notifier);
    final result = await notifier.cancel(order);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result.error ?? 'Order cancelled.')),
    );
    if (result.shouldRefresh) notifier.refresh();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(ordersProvider(status));
    final notifier = ref.read(ordersProvider(status).notifier);
    return PagedListView<PaperOrder>(
      state: state,
      onRefresh: notifier.refresh,
      onLoadMore: notifier.loadMore,
      empty: TfnEmptyState(
        icon: Icons.receipt_long_rounded,
        title: 'No $status orders',
        message: status == 'pending'
            ? 'Limit orders waiting for their price will show up here.'
            : 'Nothing here yet.',
      ),
      itemBuilder: (context, order) => OrderTile(
        order: order,
        onCancel: order.isPending ? () => _cancel(context, ref, order) : null,
      ),
    );
  }
}
