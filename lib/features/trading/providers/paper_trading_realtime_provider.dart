import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/realtime/reverb_socket_service.dart';
import '../../../core/widgets/app_messenger.dart';
import '../../auth/providers/auth_provider.dart';
import '../../wallet/providers/paper_wallet_provider.dart';
import '../models/order_rejection.dart';
import '../models/order_result_model.dart';
import '../models/paper_order_model.dart';
import '../utils/money_format.dart';
import '../utils/trade_format.dart';
import 'paper_trading_refresh_provider.dart';

/// The realtime channel for a user's order updates
/// (docs/paper-trading/PHASE_2 §4).
String orderUpdatesChannel(int userId) => 'paper-trading.user.$userId';

/// The event name sent on [orderUpdatesChannel].
///
/// On the wire it is exactly `order.updated`. The docs write it with a leading
/// dot (`.order.updated`) only for Laravel Echo (the web client); a
/// Pusher-protocol client like ours must use the plain name, or it never
/// matches and silently receives nothing. (Found by probing the live server:
/// the pushed message's `event` field is `order.updated`.)
const String orderUpdatedEvent = 'order.updated';

/// Words for an order update the user did not just cause on screen, or `null`
/// when no message is needed.
///
/// Messages are shown for things that happen in the background:
///  - a limit order that **filled** (at the limit price);
///  - a limit order that **expired** at the market close;
///  - a pending limit order the server **rejected** at fill time;
///  - a **system** trade (quarter end, auto square-off, expiry, IPO).
///
/// No message for: a limit order being placed, a cancel, or the user's own
/// market order — the ticket and the lists already show those immediately.
String? orderUpdateMessage(OrderUpdate update) {
  final order = update.order;
  final side = order.side == OrderSide.buy ? 'bought' : 'sold';
  final what = '${order.quantity} ${order.symbol}';

  // A trade the system made for the user, e.g. at quarter end.
  final system = systemSourceLabel(order.source);
  if (system != null && order.isExecuted) {
    final price = formatMoney(update.trade?.price ?? order.executedPrice);
    return '$system: $side $what at $price.';
  }

  if (order.orderType != OrderType.limit) return null;
  switch (order.status) {
    case 'executed':
      return 'Limit order filled: $side $what at '
          '${formatMoney(order.executedPrice)}.';
    case 'expired':
      return 'Limit order expired: your ${order.side.name} order for $what '
          'was not filled by the market close.';
    case 'rejected':
      return 'Limit order rejected: '
          '${OrderRejection.messageForReason(order.rejectionReason)}';
    default:
      return null;
  }
}

/// Reacts to server pushes about the user's orders.
///
/// On every `order.updated` event it (1) updates the header money from the
/// event's wallet block, (2) shows a short message for background outcomes (see
/// [orderUpdateMessage]), and (3) asks every open list to reload. After a
/// dropped connection comes back it reloads too, because events sent while
/// offline are not replayed.
class PaperTradingRealtime {
  final Ref _ref;
  Timer? _refreshTimer;

  /// `orderId:status` pairs already announced, so a repeated delivery of the
  /// same event never shows the same message twice.
  final Set<String> _announced = {};

  /// Constructs the handler. The provider below wires it to the socket.
  PaperTradingRealtime(this._ref);

  /// Handles one decoded `order.updated` payload.
  void onUpdate(OrderUpdate update) {
    final wallet = update.wallet;
    if (wallet != null) {
      _ref.read(paperWalletProvider.notifier).applyBalances(wallet);
    }

    final key = '${update.order.id}:${update.order.status}';
    final message = orderUpdateMessage(update);
    if (message != null && _announced.add(key)) {
      showAppMessage(message);
    }
    _scheduleRefresh();
  }

  /// Called when the socket reconnects after a drop: reload everything, since
  /// events may have been missed meanwhile.
  void onReconnected() => _scheduleRefresh();

  /// Reloads the wallet and every open list, a moment later.
  ///
  /// The short delay merges bursts (the ticket's own refresh plus the event it
  /// caused, or several fills at once) into one reload.
  void _scheduleRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer(const Duration(milliseconds: 400), () {
      _ref.read(paperWalletProvider.notifier).load(silent: true);
      requestPaperTradingRefresh(_ref);
    });
  }

  /// Stops any pending reload. Called when the provider is disposed.
  void dispose() => _refreshTimer?.cancel();
}

/// Listens to the user's order updates for as long as it is watched.
///
/// Watch it from the screen that is up while the user trades (the Market
/// gate, once the wallet is active). It subscribes to the private channel
/// `paper-trading.user.{id}` and unsubscribes when no longer watched, and
/// starts over if the user logs out and in as someone else.
final paperTradingRealtimeProvider =
    Provider.autoDispose<PaperTradingRealtime>((ref) {
  final handler = PaperTradingRealtime(ref);
  ref.onDispose(handler.dispose);

  final token = ref.watch(authProvider.select((auth) => auth.token));
  final userId = ref.watch(authProvider.select((auth) => auth.user?.id));
  if (token == null || userId == null) return handler;

  final socket = ref.watch(reverbSocketServiceProvider);

  final updates = socket
      .listenToPrivateChannel(
    channelName: orderUpdatesChannel(userId),
    eventName: orderUpdatedEvent,
    token: token,
  )
      .listen((payload) {
    // A malformed event must never crash the app: skip it.
    try {
      handler.onUpdate(OrderUpdate.fromJson(payload));
    } catch (_) {}
  });
  ref.onDispose(updates.cancel);

  // Remember whether the socket was ever down, so only a RE-connect (not the
  // first connect) triggers a reload.
  var wasDown = false;
  final connection = socket.connectionStatus.listen((connected) {
    if (!connected) {
      wasDown = true;
    } else if (wasDown) {
      wasDown = false;
      handler.onReconnected();
    }
  });
  ref.onDispose(connection.cancel);

  return handler;
});
