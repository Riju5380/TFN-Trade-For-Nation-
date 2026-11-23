/// Test doubles for the Phase 2 order engine and live instruments - no real
/// network touched by any widget test that uses these.
library;

import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/models/order_preview_model.dart';
import 'package:tfn/features/trading/models/order_result_model.dart';
import 'package:tfn/features/trading/models/paged_result_model.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/models/paper_position_model.dart';
import 'package:tfn/features/trading/models/paper_trade_model.dart';
import 'package:tfn/features/trading/models/wallet_balances_model.dart';
import 'package:tfn/features/trading/models/wallet_transaction_model.dart';
import 'package:tfn/features/trading/repository/instruments_repository.dart';
import 'package:tfn/features/trading/repository/paper_trading_repository.dart';

/// Builds a live-style equity [Instrument] (it has a server id, so it can be
/// traded) for tests.
Instrument testEquity(
  int id,
  String symbol, {
  double price = 250,
  bool isStale = false,
  bool isTradable = true,
}) {
  return Instrument(
    id: id,
    symbol: symbol,
    name: '$symbol Ltd',
    price: price,
    changeAmount: 1,
    changePercent: 0.4,
    high: price + 5,
    low: price - 5,
    prevClose: price - 1,
    segment: MarketSegment.equity,
    tickSize: '0.05',
    isStale: isStale,
    isTradable: isTradable,
  );
}

/// In-memory [InstrumentsRepository]. Defaults to RELIANCE and TCS; set
/// [error] to make the fetch fail. [queries] records every search text asked,
/// so tests can check debouncing.
class FakeInstrumentsRepository implements InstrumentsRepository {
  /// The instruments returned (filtered by the query, like the server does).
  List<Instrument> instruments;

  /// Set to make [fetchInstruments] throw.
  Object? error;

  /// Every `q` value requested, in order.
  final List<String?> queries = [];

  /// Constructs the fake.
  FakeInstrumentsRepository({List<Instrument>? instruments})
      : instruments = instruments ??
            [
              testEquity(101, 'RELIANCE', price: 2874.30),
              testEquity(102, 'TCS', price: 4100),
            ];

  @override
  Future<PagedResult<Instrument>> fetchInstruments({
    required String token,
    required String segment,
    String? query,
    int page = 1,
    int perPage = 100,
  }) async {
    queries.add(query);
    if (error != null) throw error!;
    final q = (query ?? '').trim().toLowerCase();
    final matches = instruments
        .where((i) =>
            q.isEmpty ||
            i.symbol.toLowerCase().contains(q) ||
            i.name.toLowerCase().contains(q))
        .toList();
    return PagedResult(items: matches, currentPage: 1, lastPage: 1);
  }
}

/// In-memory [PaperTradingRepository] for the order ticket. Records what was
/// asked and answers with configurable results.
class FakePaperTradingRepository implements PaperTradingRepository {
  /// What previews answer. Defaults to an OK preview.
  OrderPreview preview;

  /// Set to make [previewOrder] throw.
  Object? previewError;

  /// Set to make [placeOrder] throw (cleared by tests to simulate recovery).
  Object? placeError;

  /// Set to make [cancelOrder] throw.
  Object? cancelError;

  /// What [placeOrder] returns; defaults to an executed market buy.
  OrderResult? placeResult;

  /// How many times each call ran.
  int previewCalls = 0;
  int placeCalls = 0;
  int cancelCalls = 0;

  /// The client ids [placeOrder] saw, in order.
  final List<String> placedClientIds = [];

  /// The last order type and limit price [placeOrder] received.
  OrderType? lastOrderType;
  String? lastLimitPrice;

  /// Constructs the fake with an OK preview.
  FakePaperTradingRepository({OrderPreview? preview})
      : preview = preview ??
            const OrderPreview(
              ok: true,
              priceUsed: 250,
              contractValue: 2500,
              charges: 0,
              cashRequired: 2500,
              marginRequired: 0,
              availableBalance: 1000000,
              availableAfter: 997500,
            );

  /// An executed-order result like the server's `201` for a market buy.
  static OrderResult executedResult() {
    return OrderResult.fromJson({
      'order': {
        'id': 5001,
        'instrument_id': 101,
        'symbol': 'RELIANCE',
        'segment': 'equity',
        'side': 'buy',
        'order_type': 'market',
        'quantity': 1,
        'limit_price': null,
        'status': 'executed',
        'executed_price': '250.00',
        'executed_at': '2026-11-04T04:30:00Z',
        'blocked_amount': '0.00',
        'rejection_reason': null,
        'source': 'user',
        'created_at': '2026-11-04T04:30:00Z',
      },
      'trade': {
        'id': 9001,
        'price': '250.00',
        'quantity': 1,
        'contract_value': '250.00',
        'charges': '0.00',
        'cash_effect': '-250.00',
        'realized_pnl': null,
        'position_effect': 'open',
        'net_quantity_after': 1,
      },
      'wallet': {
        'balance': '999750.00',
        'blocked_balance': '0.00',
        'available_balance': '999750.00',
      },
    });
  }

  /// A pending limit-order result.
  static OrderResult pendingResult() {
    return OrderResult.fromJson({
      'order': {
        'id': 5002,
        'instrument_id': 101,
        'symbol': 'RELIANCE',
        'segment': 'equity',
        'side': 'buy',
        'order_type': 'limit',
        'quantity': 1,
        'limit_price': '245.00',
        'status': 'pending',
        'executed_price': null,
        'executed_at': null,
        'blocked_amount': '245.00',
        'rejection_reason': null,
        'source': 'user',
        'created_at': '2026-11-04T04:30:00Z',
      },
      'trade': null,
      'wallet': {
        'balance': '1000000.00',
        'blocked_balance': '245.00',
        'available_balance': '999755.00',
      },
    });
  }

  @override
  Future<OrderPreview> previewOrder({
    required String token,
    required int instrumentId,
    required OrderSide side,
    required int quantity,
    required OrderType orderType,
    String? limitPrice,
  }) async {
    previewCalls++;
    if (previewError != null) throw previewError!;
    return preview;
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
  }) async {
    placeCalls++;
    placedClientIds.add(clientOrderId);
    lastOrderType = orderType;
    lastLimitPrice = limitPrice;
    if (placeError != null) throw placeError!;
    return placeResult ?? executedResult();
  }

  @override
  Future<OrderResult> cancelOrder({
    required String token,
    required int orderId,
  }) async {
    cancelCalls++;
    if (cancelError != null) throw cancelError!;
    final pending = pendingResult().order;
    return OrderResult(
      order: PaperOrder(
        id: orderId,
        instrumentId: pending.instrumentId,
        symbol: pending.symbol,
        segment: pending.segment,
        side: pending.side,
        orderType: pending.orderType,
        quantity: pending.quantity,
        status: 'cancelled',
        source: 'user',
        limitPrice: pending.limitPrice,
      ),
      wallet: const WalletBalances(
        balance: 1000000,
        blockedBalance: 0,
        availableBalance: 1000000,
      ),
    );
  }

  @override
  Future<PagedResult<PaperOrder>> fetchOrders({
    required String token,
    String? status,
    String? segment,
    int page = 1,
    int perPage = 25,
  }) async =>
      const PagedResult(items: [], currentPage: 1, lastPage: 1);

  @override
  Future<PositionsResult> fetchPositions({
    required String token,
    String? segment,
  }) async =>
      const PositionsResult(positions: [], totals: PositionTotals());

  @override
  Future<OrderResult> squareOff({
    required String token,
    required int positionId,
    required String clientOrderId,
  }) async =>
      executedResult();

  @override
  Future<SquareOffAllResult> squareOffAll({
    required String token,
    required String segment,
    required String clientOrderId,
  }) async =>
      const SquareOffAllResult(
        results: [],
        wallet: WalletBalances(
          balance: 0,
          blockedBalance: 0,
          availableBalance: 0,
        ),
      );

  @override
  Future<List<PaperPosition>> fetchHoldings({required String token}) async =>
      const [];

  @override
  Future<PagedResult<PaperTrade>> fetchTrades({
    required String token,
    String? segment,
    DateTime? from,
    DateTime? to,
    String? source,
    int page = 1,
    int perPage = 25,
  }) async =>
      const PagedResult(items: [], currentPage: 1, lastPage: 1);

  @override
  Future<PagedResult<WalletTransaction>> fetchLedger({
    required String token,
    int page = 1,
    int perPage = 25,
  }) async =>
      const PagedResult(items: [], currentPage: 1, lastPage: 1);
}
