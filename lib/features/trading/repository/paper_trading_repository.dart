/// Data access for the Paper Trading order engine
/// (docs/paper-trading/PHASE_2_Equity_and_Order_Engine.md §3).
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/order_preview_model.dart';
import '../models/order_result_model.dart';
import '../models/paged_result_model.dart';
import '../models/paper_order_model.dart';
import '../models/paper_position_model.dart';
import '../models/paper_trade_model.dart';
import '../models/wallet_transaction_model.dart';

/// Everything the order ticket, order book, portfolio, trades and ledger
/// screens need from the server.
///
/// An interface (not just the API class) so widget tests can override
/// [paperTradingRepositoryProvider] with an in-memory fake instead of hitting
/// the network — the same pattern as the other features' repositories.
///
/// Every call needs an active wallet. Failures throw an `ApiException`; use
/// `OrderRejection.fromException` to turn a 422/403 into friendly text.
abstract class PaperTradingRepository {
  /// `POST /orders/preview` — cost of an order before confirming. Writes
  /// nothing and always answers 200 (`ok` true/false).
  ///
  /// Send [limitPrice] (a string, as the backend wants) only for a limit
  /// order.
  Future<OrderPreview> previewOrder({
    required String token,
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    String? limitPrice,
    bool inLots = false,
  });

  /// `POST /orders` — places the order. [clientOrderId] is a UUID created
  /// once per user action: tapping twice, or retrying after a timeout with
  /// the SAME id, never creates a second order (idempotency, PHASE_2 §7).
  /// Limited to 30 requests a minute.
  Future<OrderResult> placeOrder({
    required String token,
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    required String clientOrderId,
    String? limitPrice,
    bool inLots = false,
  });

  /// `GET /orders` — order history, newest first (includes rejected and
  /// system orders). [status] is `pending|executed|cancelled|rejected|expired`.
  Future<PagedResult<PaperOrder>> fetchOrders({
    required String token,
    String? status,
    String? segment,
    int page = 1,
    int perPage = 25,
  });

  /// `DELETE /orders/{id}` — cancels a pending order and releases its held
  /// money. A 422 `cancel_not_allowed` means it already filled.
  Future<OrderResult> cancelOrder(
      {required String token, required int orderId});

  /// `GET /positions` — open positions and totals, optionally for one
  /// segment.
  Future<PositionsResult> fetchPositions({
    required String token,
    String? segment,
  });

  /// `POST /positions/{id}/square-off` — closes one position with a market
  /// order for its full quantity.
  Future<OrderResult> squareOff({
    required String token,
    required int positionId,
    required String clientOrderId,
  });

  /// `POST /positions/square-off-all` — closes every open position of one
  /// segment. Always HTTP 200; check each item's `ok`.
  Future<SquareOffAllResult> squareOffAll({
    required String token,
    required String segment,
    required String clientOrderId,
  });

  /// `GET /holdings` — equity long positions only.
  Future<List<PaperPosition>> fetchHoldings({required String token});

  /// `GET /trades` — executed trades, newest first. [from] and [to] are
  /// inclusive IST dates, sent as `YYYY-MM-DD`.
  Future<PagedResult<PaperTrade>> fetchTrades({
    required String token,
    String? segment,
    DateTime? from,
    DateTime? to,
    String? source,
    int page = 1,
    int perPage = 25,
  });

  /// `GET /wallet/transactions` — the cash ledger, newest first.
  Future<PagedResult<WalletTransaction>> fetchLedger({
    required String token,
    int page = 1,
    int perPage = 25,
  });
}

/// Real [PaperTradingRepository] talking to the Laravel backend.
class ApiPaperTradingRepository implements PaperTradingRepository {
  final ApiClient _client;

  /// Constructs the repository around a shared [ApiClient].
  ApiPaperTradingRepository(this._client);

  /// Builds the JSON body shared by preview and place: exactly one of
  /// `quantity`/`lots` (equity uses shares), and `limit_price` ONLY for limit
  /// orders — the server rejects it on a market order.
  Map<String, dynamic> _orderBody({
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    String? limitPrice,
    bool inLots = false,
  }) {
    return {
      'instrument_id': instrumentId,
      'side': side.apiValue,
      // Futures are ordered in LOTS; the server multiplies by the lot size.
      (inLots ? 'lots' : 'quantity'): quantity,
      'order_type': orderType.apiValue,
      if (orderType == OrderType.limit && limitPrice != null)
        'limit_price': limitPrice,
    };
  }

  /// Formats a date as `YYYY-MM-DD` for the trades filter.
  String _date(DateTime d) => '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  @override
  Future<OrderPreview> previewOrder({
    required String token,
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    String? limitPrice,
    bool inLots = false,
  }) async {
    final json = await _client.post(
      '/paper-trading/orders/preview',
      body: _orderBody(
        instrumentId: instrumentId,
        side: side,
        quantity: quantity,
        orderType: orderType,
        limitPrice: limitPrice,
        inLots: inLots,
      ),
      token: token,
    );
    return OrderPreview.fromJson(json);
  }

  @override
  Future<OrderResult> placeOrder({
    required String token,
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    required String clientOrderId,
    String? limitPrice,
    bool inLots = false,
  }) async {
    final json = await _client.post(
      '/paper-trading/orders',
      body: {
        ..._orderBody(
          instrumentId: instrumentId,
          side: side,
          quantity: quantity,
          orderType: orderType,
          limitPrice: limitPrice,
          inLots: inLots,
        ),
        'client_order_id': clientOrderId,
      },
      token: token,
    );
    return OrderResult.fromJson(json);
  }

  @override
  Future<PagedResult<PaperOrder>> fetchOrders({
    required String token,
    String? status,
    String? segment,
    int page = 1,
    int perPage = 25,
  }) async {
    final json = await _client.get(
      '/paper-trading/orders',
      query: {
        if (status != null) 'status': status,
        if (segment != null) 'segment': segment,
        'page': '$page',
        'per_page': '$perPage',
      },
      token: token,
    );
    return PagedResult.fromJson(json, PaperOrder.fromJson);
  }

  @override
  Future<OrderResult> cancelOrder({
    required String token,
    required int orderId,
  }) async {
    final json =
        await _client.delete('/paper-trading/orders/$orderId', token: token);
    return OrderResult.fromJson(json);
  }

  @override
  Future<PositionsResult> fetchPositions({
    required String token,
    String? segment,
  }) async {
    final json = await _client.get(
      '/paper-trading/positions',
      query: {if (segment != null) 'segment': segment},
      token: token,
    );
    return PositionsResult.fromJson(json);
  }

  @override
  Future<OrderResult> squareOff({
    required String token,
    required int positionId,
    required String clientOrderId,
  }) async {
    // Sending `segment` here would be a 422, so only the id goes in the body.
    final json = await _client.post(
      '/paper-trading/positions/$positionId/square-off',
      body: {'client_order_id': clientOrderId},
      token: token,
    );
    return OrderResult.fromJson(json);
  }

  @override
  Future<SquareOffAllResult> squareOffAll({
    required String token,
    required String segment,
    required String clientOrderId,
  }) async {
    final json = await _client.post(
      '/paper-trading/positions/square-off-all',
      body: {'segment': segment, 'client_order_id': clientOrderId},
      token: token,
    );
    return SquareOffAllResult.fromJson(json);
  }

  @override
  Future<List<PaperPosition>> fetchHoldings({required String token}) async {
    final json = await _client.get('/paper-trading/holdings', token: token);
    return (json['holdings'] as List? ?? [])
        .map((row) => PaperPosition.fromJson(row as Map<String, dynamic>))
        .where((p) => !p.isFlat)
        .toList();
  }

  @override
  Future<PagedResult<PaperTrade>> fetchTrades({
    required String token,
    String? segment,
    DateTime? from,
    DateTime? to,
    String? source,
    int page = 1,
    int perPage = 25,
  }) async {
    final json = await _client.get(
      '/paper-trading/trades',
      query: {
        if (segment != null) 'segment': segment,
        if (from != null) 'from': _date(from),
        if (to != null) 'to': _date(to),
        if (source != null) 'source': source,
        'page': '$page',
        'per_page': '$perPage',
      },
      token: token,
    );
    return PagedResult.fromJson(json, PaperTrade.fromJson);
  }

  @override
  Future<PagedResult<WalletTransaction>> fetchLedger({
    required String token,
    int page = 1,
    int perPage = 25,
  }) async {
    final json = await _client.get(
      '/paper-trading/wallet/transactions',
      query: {'page': '$page', 'per_page': '$perPage'},
      token: token,
    );
    return PagedResult.fromJson(json, WalletTransaction.fromJson);
  }
}

/// Provider exposing the [PaperTradingRepository] the app should use.
/// Overridden with a fake in widget tests.
final paperTradingRepositoryProvider = Provider<PaperTradingRepository>(
  (ref) => ApiPaperTradingRepository(ref.watch(apiClientProvider)),
);
