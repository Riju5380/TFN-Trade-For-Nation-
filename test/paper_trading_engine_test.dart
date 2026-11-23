import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/order_preview_model.dart';
import 'package:tfn/features/trading/models/order_rejection.dart';
import 'package:tfn/features/trading/models/order_result_model.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/models/paper_position_model.dart';
import 'package:tfn/features/trading/models/wallet_balances_model.dart';
import 'package:tfn/features/trading/models/wallet_transaction_model.dart';
import 'package:tfn/features/trading/repository/paper_trading_repository.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_wallet.dart';

/// Order JSON copied from docs/paper-trading/PHASE_2 §9.
const _orderJson = {
  'id': 5002,
  'instrument_id': 101,
  'symbol': 'RELIANCE',
  'segment': 'equity',
  'side': 'buy',
  'order_type': 'limit',
  'quantity': 100,
  'limit_price': '245.00',
  'status': 'pending',
  'executed_price': null,
  'executed_at': null,
  'blocked_amount': '24500.00',
  'rejection_reason': null,
  'source': 'user',
  'created_at': '2026-11-04T04:30:00Z',
};

const _walletBlock = {
  'balance': '1000000.00',
  'blocked_balance': '24500.00',
  'available_balance': '975500.00',
};

/// Builds a repository whose HTTP layer is [handler], and records requests.
ApiPaperTradingRepository _repoWith(
  Future<http.Response> Function(http.Request request) handler,
) {
  return ApiPaperTradingRepository(
    ApiClient(client: MockClient(handler)),
  );
}

http.Response _json(Object body, [int status = 200]) => http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Tests for the Phase 2 data layer: wallet fields, model parsing against the
/// backend's exact JSON, request building, error mapping, and the
/// "re-check the wallet when the app resumes" rule.
void main() {
  group('wallet model', () {
    test('parses the 9-key wallet; balance is a number, the rest strings', () {
      final wallet = PaperWallet.fromJson({
        'balance': 971257,
        'is_active': true,
        'quarter_start_date': '2026-10-01T00:00:00+00:00',
        'quarter_end_date': '2026-12-31T00:00:00+00:00',
        'blocked_balance': '1000.00',
        'available_balance': '970257.00',
        'unrealized_pnl': '57.00',
        'account_value': '1000057.00',
        'margin_used': '0.00',
      });
      expect(wallet.balance, 971257);
      expect(wallet.availableBalance, 970257);
      expect(wallet.blockedBalance, 1000);
      expect(wallet.unrealizedPnl, 57);
      expect(wallet.accountValue, 1000057);
    });

    test('an old 4-key wallet falls back to balance', () {
      final wallet = PaperWallet.fromJson({
        'balance': 100000,
        'is_active': true,
      });
      expect(wallet.availableBalance, 100000);
      expect(wallet.blockedBalance, 0);
    });

    test('withBalances replaces only the cash figures', () {
      final wallet = PaperWallet.fromJson({
        'balance': 100,
        'is_active': true,
        'unrealized_pnl': '5.00',
      }).withBalances(WalletBalances.fromJson(_walletBlock));
      expect(wallet.availableBalance, 975500);
      expect(wallet.blockedBalance, 24500);
      expect(wallet.unrealizedPnl, 5);
      expect(wallet.isActive, isTrue);
    });
  });

  group('models', () {
    test('order parses a pending limit order', () {
      final order = PaperOrder.fromJson(_orderJson);
      expect(order.isPending, isTrue);
      expect(order.side, OrderSide.buy);
      expect(order.orderType, OrderType.limit);
      expect(order.limitPrice, '245.00');
      expect(order.blockedAmount, 24500);
      expect(order.executedPrice, isNull);
      expect(order.isSystem, isFalse);
    });

    test('order result parses a pending order with no trade', () {
      final result = OrderResult.fromJson({
        'order': _orderJson,
        'trade': null,
        'wallet': _walletBlock,
      });
      expect(result.trade, isNull);
      expect(result.wallet.availableBalance, 975500);
    });

    test('stale position keeps nulls and shows a short as positive size', () {
      final position = PaperPosition.fromJson({
        'id': 78,
        'instrument_id': 102,
        'symbol': 'SHORTCO',
        'segment': 'equity',
        'side': 'short',
        'net_quantity': -100,
        'average_price': '200.00',
        'ltp': null,
        'margin_blocked': '4000.00',
        'unrealized_pnl': null,
        'realized_pnl': '0.00',
        'day_change_percent': null,
        'is_stale': true,
      });
      expect(position.isShort, isTrue);
      expect(position.quantity, 100);
      expect(position.ltp, isNull);
      expect(position.unrealizedPnl, isNull);
      expect(position.isStale, isTrue);
    });

    test('positions result drops flat rows', () {
      final result = PositionsResult.fromJson({
        'positions': [
          {
            'id': 1,
            'instrument_id': 1,
            'symbol': 'A',
            'segment': 'equity',
            'side': 'short',
            'net_quantity': 0,
            'average_price': '1.00',
          },
          {
            'id': 2,
            'instrument_id': 2,
            'symbol': 'B',
            'segment': 'equity',
            'side': 'long',
            'net_quantity': 5,
            'average_price': '1.00',
          },
        ],
        'totals': {
          'unrealized_pnl': '100.00',
          'realized_pnl': '0.00',
          'margin_blocked': '4000.00',
        },
      });
      expect(result.positions.map((p) => p.symbol), ['B']);
      expect(result.totals.marginBlocked, 4000);
    });

    test('order.updated with a flat or null position gives no position', () {
      final base = {
        'order': _orderJson,
        'trade': null,
        'wallet': _walletBlock,
      };
      expect(
          OrderUpdate.fromJson({...base, 'position': null}).position, isNull);
      expect(
        OrderUpdate.fromJson({
          ...base,
          'position': {'id': 1, 'net_quantity': 0, 'side': 'short'},
        }).position,
        isNull,
      );
      expect(
        OrderUpdate.fromJson({
          ...base,
          'position': {'id': 1, 'net_quantity': 10},
        }).position,
        isNotNull,
      );
    });

    test('square-off-all counts failed items', () {
      final result = SquareOffAllResult.fromJson({
        'results': [
          {'position_id': 77, 'ok': true, 'order': _orderJson},
          {
            'position_id': 78,
            'ok': false,
            'reason': 'stale_price',
            'message': 'Live prices are paused. Please try again shortly.',
          },
        ],
        'wallet': _walletBlock,
      });
      expect(result.failedCount, 1);
      expect(result.results.last.message, contains('paused'));
    });

    test('preview refusal has null figures and a reason', () {
      final preview = OrderPreview.fromJson({
        'instrument_id': 101,
        'price_used': null,
        'contract_value': null,
        'charges': null,
        'cash_required': null,
        'margin_required': null,
        'available_balance': null,
        'available_after': null,
        'will_open_short': false,
        'ok': false,
        'reason': 'market_closed',
      });
      expect(preview.ok, isFalse);
      expect(preview.cashRequired, isNull);
      expect(preview.reason, 'market_closed');
      expect(preview.heldAmount, 0);
    });

    test('ledger row labels a granted quarter as Quarter credit', () {
      final row = WalletTransaction.fromJson({
        'type': 'credit',
        'amount': '1000000.00',
        'balance_after': '1000000.00',
        'reference_type': 'subscription_payment',
        'reference_id': 7,
        'created_at': '2026-11-01T10:00:00Z',
      });
      expect(row.isCredit, isTrue);
      expect(row.label, 'Quarter credit');
    });
  });

  group('rejection messages', () {
    OrderRejection from(Map<String, dynamic> body, [int status = 422]) =>
        OrderRejection.fromException(ApiException(
          statusCode: status,
          message: body['message'] as String? ?? '',
          body: body,
        ));

    test('insufficient_funds shows required and available', () {
      final r = from({
        'message': 'Not enough available balance for this order.',
        'reason': 'insufficient_funds',
        'required': '25000.00',
        'available': '1000.00',
      });
      expect(r.message, contains('₹25,000'));
      expect(r.message, contains('₹1,000'));
    });

    test('invalid_price covers the range and tick-size variants', () {
      expect(
        from({
          'reason': 'invalid_price',
          'lowest': '200.00',
          'highest': '300.00'
        }).message,
        'Limit price must be between ₹200 and ₹300.',
      );
      expect(
        from({'reason': 'invalid_price', 'tick_size': '0.05'}).message,
        contains('0.05'),
      );
      expect(
          from({'reason': 'invalid_price'}).message, contains('not allowed'));
    });

    test('segment_disabled and limit_orders_disabled set their flags', () {
      expect(
          from({'reason': 'segment_disabled'}, 403).isSegmentDisabled, isTrue);
      expect(from({'reason': 'limit_orders_disabled'}).isLimitDisabled, isTrue);
      expect(from({'reason': 'cancel_not_allowed'}).isCancelNotAllowed, isTrue);
    });

    test('unknown reason falls back to the server message', () {
      expect(
        from({'message': 'Something new.', 'reason': 'brand_new'}).message,
        'Something new.',
      );
    });

    test('preview reason maps without extras', () {
      expect(OrderRejection.messageForReason('market_closed'),
          'The market is closed right now.');
    });
  });

  group('repository requests', () {
    test('placeOrder sends limit_price only for limit orders', () async {
      late http.Request seen;
      final repo = _repoWith((request) async {
        seen = request;
        return _json({
          'order': _orderJson,
          'trade': null,
          'wallet': _walletBlock,
        }, 201);
      });

      await repo.placeOrder(
        token: 't',
        instrumentId: 101,
        side: OrderSide.buy,
        quantity: 100,
        orderType: OrderType.limit,
        limitPrice: '245.00',
        clientOrderId: 'uuid-1',
      );
      var body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(seen.url.path, endsWith('/paper-trading/orders'));
      expect(seen.headers['Authorization'], 'Bearer t');
      expect(body['limit_price'], '245.00');
      expect(body['client_order_id'], 'uuid-1');
      expect(body['quantity'], 100);

      await repo.placeOrder(
        token: 't',
        instrumentId: 101,
        side: OrderSide.sell,
        quantity: 5,
        orderType: OrderType.market,
        limitPrice: '999.00', // must be ignored for market orders
        clientOrderId: 'uuid-2',
      );
      body = jsonDecode(seen.body) as Map<String, dynamic>;
      expect(body.containsKey('limit_price'), isFalse);
      expect(body['side'], 'sell');
    });

    test('a 422 refusal surfaces the reason and extras', () async {
      final repo = _repoWith((_) async => _json({
            'message': 'Not enough available balance for this order.',
            'reason': 'insufficient_funds',
            'required': '25000.00',
            'available': '1000.00',
          }, 422));
      try {
        await repo.placeOrder(
          token: 't',
          instrumentId: 1,
          side: OrderSide.buy,
          quantity: 1,
          orderType: OrderType.market,
          clientOrderId: 'x',
        );
        fail('should have thrown');
      } on ApiException catch (e) {
        final rejection = OrderRejection.fromException(e);
        expect(rejection.reason, 'insufficient_funds');
        expect(rejection.extras['required'], '25000.00');
      }
    });

    test('cancelOrder uses DELETE on the order id', () async {
      late http.Request seen;
      final repo = _repoWith((request) async {
        seen = request;
        return _json({
          'order': {
            ..._orderJson,
            'status': 'cancelled',
            'blocked_amount': '0.00'
          },
          'wallet': {
            'balance': '1000000.00',
            'blocked_balance': '0.00',
            'available_balance': '1000000.00',
          },
        });
      });
      final result = await repo.cancelOrder(token: 't', orderId: 5002);
      expect(seen.method, 'DELETE');
      expect(seen.url.path, endsWith('/paper-trading/orders/5002'));
      expect(result.order.status, 'cancelled');
      expect(result.wallet.blockedBalance, 0);
    });

    test('fetchOrders builds the status, page and per_page query', () async {
      late http.Request seen;
      final repo = _repoWith((request) async {
        seen = request;
        return _json({
          'data': [_orderJson],
          'links': {},
          'meta': {'current_page': 1, 'last_page': 3},
        });
      });
      final page = await repo.fetchOrders(token: 't', status: 'pending');
      expect(seen.url.queryParameters['status'], 'pending');
      expect(seen.url.queryParameters['per_page'], '25');
      expect(page.items.single.id, 5002);
      expect(page.hasMore, isTrue);
    });

    test('fetchTrades formats dates as YYYY-MM-DD', () async {
      late http.Request seen;
      final repo = _repoWith((request) async {
        seen = request;
        return _json({'data': [], 'links': {}, 'meta': {}});
      });
      await repo.fetchTrades(
        token: 't',
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 6),
        segment: 'equity',
      );
      expect(seen.url.queryParameters['from'], '2026-11-01');
      expect(seen.url.queryParameters['to'], '2026-11-06');
      expect(seen.url.queryParameters['segment'], 'equity');
    });

    test('squareOff sends only client_order_id', () async {
      late http.Request seen;
      final repo = _repoWith((request) async {
        seen = request;
        return _json({
          'order': {..._orderJson, 'status': 'executed'},
          'trade': {
            'id': 9002,
            'price': '260.00',
            'quantity': 10,
            'contract_value': '2600.00',
            'charges': '0.00',
            'cash_effect': '2600.00',
            'realized_pnl': '100.00',
            'position_effect': 'close',
            'net_quantity_after': 0,
          },
          'wallet': _walletBlock,
        }, 201);
      });
      final result = await repo.squareOff(
        token: 't',
        positionId: 77,
        clientOrderId: 'uuid-3',
      );
      expect(jsonDecode(seen.body), {'client_order_id': 'uuid-3'});
      expect(seen.url.path, endsWith('/positions/77/square-off'));
      expect(result.trade!.realizedPnl, 100);
    });

    test('holdings drop flat rows', () async {
      final repo = _repoWith((_) async => _json({
            'holdings': [
              {
                'id': 77,
                'instrument_id': 101,
                'symbol': 'OWNED',
                'segment': 'equity',
                'side': 'long',
                'net_quantity': 10,
                'average_price': '250.00',
                'ltp': '250.00',
              },
            ],
          }));
      final holdings = await repo.fetchHoldings(token: 't');
      expect(holdings.single.symbol, 'OWNED');
    });
  });

  group('wallet refresh on resume', () {
    testWidgets('an admin-granted wallet shows up when the app resumes',
        (WidgetTester tester) async {
      // Starts with no wallet (the subscribe gate), as before the grant.
      final repository = FakePaperWalletRepository(wallet: PaperWallet.none);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(repository: repository),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      expect(find.text('Start paper trading'), findsOneWidget);
      final callsBefore = repository.fetchCalls;

      // The admin activates the wallet while the app is in the background.
      repository.wallet = activeTestWallet();
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(repository.fetchCalls, greaterThan(callsBefore));
      expect(find.text('Start paper trading'), findsNothing);
      expect(find.text('Available balance'), findsOneWidget);
    });

    testWidgets('a failed resume refresh keeps the working screen',
        (WidgetTester tester) async {
      final repository = FakePaperWalletRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(repository: repository),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      expect(find.text('Available balance'), findsOneWidget);

      repository.fetchError = Exception('offline');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      // Still showing the wallet, no error screen.
      expect(find.text('Available balance'), findsOneWidget);
      expect(find.textContaining('Could not reach'), findsNothing);
    });
  });
}
