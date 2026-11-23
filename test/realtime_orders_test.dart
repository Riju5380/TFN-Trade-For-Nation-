import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/order_result_model.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/providers/paper_trading_realtime_provider.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_reverb.dart';

/// Tests for the realtime `order.updated` listener
/// (docs/paper-trading/PHASE_2 §4): the words shown for background outcomes,
/// the path from a pushed event to the header, a message and the open lists,
/// and how it behaves across a dropped connection.
void main() {
  /// An `order.updated` payload shaped like the server's.
  Map<String, dynamic> event({
    String status = 'executed',
    String orderType = 'limit',
    String side = 'buy',
    String source = 'user',
    String? reason,
    String? executedPrice = '245.00',
    double available = 999755,
    bool withTrade = true,
  }) {
    return {
      'order': {
        'id': 5002,
        'instrument_id': 101,
        'symbol': 'RELIANCE',
        'segment': 'equity',
        'side': side,
        'order_type': orderType,
        'quantity': 10,
        'limit_price': orderType == 'limit' ? '245.00' : null,
        'status': status,
        'executed_price': status == 'executed' ? executedPrice : null,
        'executed_at': null,
        'blocked_amount': '0.00',
        'rejection_reason': reason,
        'source': source,
        'created_at': '2026-11-04T04:30:00Z',
      },
      'trade': withTrade && status == 'executed'
          ? {
              'id': 9010,
              'price': executedPrice,
              'quantity': 10,
              'contract_value': '2450.00',
              'charges': '0.00',
              'cash_effect': '-2450.00',
              'realized_pnl': null,
              'position_effect': 'open',
              'net_quantity_after': 10,
            }
          : null,
      'position': null,
      'wallet': {
        'balance': '$available',
        'blocked_balance': '0.00',
        'available_balance': '$available',
      },
    };
  }

  group('orderUpdateMessage', () {
    String? say(Map<String, dynamic> payload) =>
        orderUpdateMessage(OrderUpdate.fromJson(payload));

    test('a limit order that fills is announced', () {
      expect(
          say(event()), 'Limit order filled: bought 10 RELIANCE at ₹245.00.');
      expect(say(event(side: 'sell')),
          'Limit order filled: sold 10 RELIANCE at ₹245.00.');
    });

    test('an expired limit order says it was not filled', () {
      expect(say(event(status: 'expired')),
          contains('expired: your buy order for 10 RELIANCE'));
    });

    test('a rejected pending order gives the reason in words', () {
      expect(say(event(status: 'rejected', reason: 'insufficient_funds')),
          contains('Not enough available balance'));
    });

    test('a system trade is announced with its label', () {
      expect(
        say(event(
          source: 'quarter_end',
          orderType: 'market',
          side: 'sell',
          executedPrice: '2880.00',
        )),
        'Quarter end: sold 10 RELIANCE at ₹2,880.00.',
      );
    });

    test('no message for a placed order, a cancel or the user\'s market fill',
        () {
      expect(say(event(status: 'pending')), isNull);
      expect(say(event(status: 'cancelled')), isNull);
      expect(say(event(orderType: 'market')), isNull);
    });
  });

  group('the listener in the app', () {
    late FakeReverbSocketService socket;
    late FakePaperTradingRepository trading;
    late FakePaperWalletRepository wallet;

    /// Starts the whole app on the Market tab with the fakes behind it.
    Future<void> openMarket(WidgetTester tester) async {
      socket = FakeReverbSocketService();
      trading = FakePaperTradingRepository();
      wallet = FakePaperWalletRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(
              trading: trading,
              socket: socket,
              repository: wallet,
            ),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
    }

    /// Pushes [payload] as the server would, then lets the 400 ms merge delay
    /// and the reload finish.
    Future<void> push(WidgetTester tester, Map<String, dynamic> payload) async {
      socket.emit('paper-trading.user.1', orderUpdatedEvent, payload);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
    }

    testWidgets('subscribes to the user\'s order channel on the Market tab',
        (WidgetTester tester) async {
      await openMarket(tester);
      expect(
          socket.subscriptions, contains('paper-trading.user.1|order.updated'));
    });

    testWidgets('a filled limit order updates the header and shows a message',
        (WidgetTester tester) async {
      await openMarket(tester);
      expect(find.text('₹1,00,000'), findsOneWidget);

      // The "server" reports the new wallet when it is re-read, as it does.
      wallet.wallet = PaperWallet(
        balance: 999755,
        isActive: true,
        availableBalance: 999755,
        quarterEnd: DateTime.now().add(const Duration(days: 60)),
      );
      wallet.walletAfterVerify = wallet.wallet;
      await push(tester, event());

      expect(find.text('₹9,99,755'), findsOneWidget);
      expect(find.text('Limit order filled: bought 10 RELIANCE at ₹245.00.'),
          findsOneWidget);
    });

    testWidgets('an open Pending list updates by itself when an order fills',
        (WidgetTester tester) async {
      await openMarket(tester);
      trading.orders = [
        PaperOrder(
          id: 5002,
          instrumentId: 101,
          symbol: 'RELIANCE',
          segment: 'equity',
          side: OrderSide.buy,
          orderType: OrderType.limit,
          quantity: 10,
          status: 'pending',
          source: 'user',
          limitPrice: '245.00',
          blockedAmount: 2450,
        ),
      ];
      await tester.tap(find.byTooltip('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);

      // The limit order fills on the server, which then pushes the event.
      trading.orders = [
        PaperOrder(
          id: 5002,
          instrumentId: 101,
          symbol: 'RELIANCE',
          segment: 'equity',
          side: OrderSide.buy,
          orderType: OrderType.limit,
          quantity: 10,
          status: 'executed',
          source: 'user',
          limitPrice: '245.00',
        ),
      ];
      await push(tester, event());

      // No pull-to-refresh was needed: the pending row is gone.
      expect(find.text('No pending orders'), findsOneWidget);
    });

    testWidgets('a reconnect reloads, a first connect does not',
        (WidgetTester tester) async {
      await openMarket(tester);
      final base = wallet.fetchCalls;

      socket.setConnected(true); // the first connect: nothing to catch up on
      await tester.pump(const Duration(milliseconds: 500));
      expect(wallet.fetchCalls, base);

      socket.setConnected(false);
      socket.setConnected(true); // came back: events may have been missed
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(wallet.fetchCalls, greaterThan(base));
    });

    testWidgets('returning to the app reloads an open list (no socket needed)',
        (WidgetTester tester) async {
      await openMarket(tester);
      PaperOrder limitOrder(String status) => PaperOrder(
            id: 5002,
            instrumentId: 101,
            symbol: 'RELIANCE',
            segment: 'equity',
            side: OrderSide.buy,
            orderType: OrderType.limit,
            quantity: 10,
            status: status,
            source: 'user',
            limitPrice: '245.00',
          );
      trading.orders = [limitOrder('pending')];
      await tester.tap(find.byTooltip('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);

      // The order fills while the app is in the background...
      trading.orders = [limitOrder('executed')];
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      // ...and the user comes back.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();

      expect(find.text('No pending orders'), findsOneWidget);
    });

    testWidgets('a malformed event is ignored without crashing',
        (WidgetTester tester) async {
      await openMarket(tester);
      socket.emit('paper-trading.user.1', orderUpdatedEvent, {'order': 'oops'});
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Available balance'), findsOneWidget);
    });
  });
}
