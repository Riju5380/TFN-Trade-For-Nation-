import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_exception.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import '../models/order_rejection.dart';
import '../models/order_result_model.dart';
import '../models/paper_order_model.dart';
import '../repository/paper_trading_repository.dart';
import 'paged_list_notifier.dart';
import 'paper_trading_refresh_provider.dart';
import 'trade_action_result.dart';

/// The order book tabs, in display order. The strings are exactly what
/// `GET /orders?status=` accepts.
const List<String> orderStatuses = [
  'pending',
  'executed',
  'cancelled',
  'rejected',
  'expired',
];

/// The order list for ONE status tab, with cancel support.
///
/// Built on [PagedListNotifier] (paging, refresh, errors). Cancelling is the
/// only extra: it calls `DELETE /orders/{id}`, updates the header wallet from
/// the answer, and removes the row from the Pending tab.
class OrdersNotifier extends PagedListNotifier<PaperOrder> {
  final Ref _ref;

  /// Constructs the list for orders with [status].
  OrdersNotifier(this._ref, String status)
      : super(
          _ref,
          (token, page) =>
              _ref.read(paperTradingRepositoryProvider).fetchOrders(
                    token: token,
                    status: status,
                    page: page,
                  ),
        );

  /// Cancels the pending [order].
  ///
  /// Outcomes (PHASE_2 §6.5): `200` → released money, row removed;
  /// `422 cancel_not_allowed` → "Already filled or closed" and the list should
  /// refresh; `404` → the order is gone, refresh; anything else → a message.
  Future<TradeActionResult<OrderResult>> cancel(PaperOrder order) async {
    final token = _ref.read(authProvider).token;
    if (token == null) {
      return const TradeActionResult.failure('You are signed out.');
    }
    try {
      final result = await _ref
          .read(paperTradingRepositoryProvider)
          .cancelOrder(token: token, orderId: order.id);
      if (!mounted) return TradeActionResult.success(result);
      _ref.read(paperWalletProvider.notifier).applyBalances(result.wallet);
      mutate((items) => items.where((o) => o.id != order.id).toList());
      // The order now belongs on the Cancelled tab.
      // The cancelled order now belongs on the Cancelled tab: refresh lists.
      requestPaperTradingRefresh(_ref);
      return TradeActionResult.success(result);
    } on ApiException catch (e) {
      if (e.statusCode == 401) {
        await _ref.read(authProvider.notifier).logout();
        return const TradeActionResult.failure('You are signed out.');
      }
      if (e.statusCode == 404) {
        return const TradeActionResult.failure(
          'This order no longer exists.',
          shouldRefresh: true,
        );
      }
      final rejection = OrderRejection.fromException(e);
      return TradeActionResult.failure(
        rejection.message,
        shouldRefresh: rejection.isCancelNotAllowed,
      );
    } catch (_) {
      return const TradeActionResult.failure(
        'Could not reach the server. Check your connection.',
      );
    }
  }
}

/// The order list for one status (`pending`, `executed`, …). `autoDispose` so
/// leaving the Orders screen frees the lists; the family key is the status.
final ordersProvider = StateNotifierProvider.autoDispose
    .family<OrdersNotifier, PagedState<PaperOrder>, String>(
  (ref, status) => OrdersNotifier(ref, status),
);
