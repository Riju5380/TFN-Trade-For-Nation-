import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/order_result_model.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/models/paper_position_model.dart';
import 'package:tfn/features/trading/models/paper_trade_model.dart';
import 'package:tfn/features/trading/models/segment_status_model.dart';
import 'package:tfn/features/trading/models/wallet_balances_model.dart';
import 'package:tfn/features/trading/models/wallet_transaction_model.dart';
import 'package:tfn/features/trading/providers/trades_provider.dart';
import 'package:tfn/features/trading/screens/orders_screen.dart';
import 'package:tfn/features/trading/screens/portfolio_screen.dart';
import 'package:tfn/features/trading/screens/trades_screen.dart';
import 'package:tfn/features/wallet/screens/paper_wallet_screen.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for the Phase 2 list screens: the order book, the portfolio
/// (positions and holdings), trades, and the wallet with its cash ledger.
void main() {
  PaperOrder order(
    int id, {
    String status = 'pending',
    String symbol = 'RELIANCE',
    OrderSide side = OrderSide.buy,
    OrderType type = OrderType.limit,
    String? limitPrice = '245.00',
    double blocked = 245,
    String source = 'user',
    String? rejection,
  }) {
    return PaperOrder(
      id: id,
      instrumentId: 101,
      symbol: symbol,
      segment: 'equity',
      side: side,
      orderType: type,
      quantity: 1,
      status: status,
      source: source,
      limitPrice: limitPrice,
      executedPrice: status == 'executed' ? 250 : null,
      blockedAmount: blocked,
      rejectionReason: rejection,
      createdAt: DateTime(2026, 11, 23, 11, 46),
    );
  }

  PaperPosition position(
    int id,
    String symbol, {
    int qty = 10,
    String side = 'long',
    bool stale = false,
    double? pnl = 57,
  }) {
    return PaperPosition(
      id: id,
      instrumentId: id,
      symbol: symbol,
      segment: 'equity',
      side: side,
      netQuantity: side == 'short' ? -qty : qty,
      averagePrice: 250,
      ltp: stale ? null : 255.7,
      unrealizedPnl: stale ? null : pnl,
      isStale: stale,
      dayChangePercent: stale ? null : 0.42,
      marginBlocked: side == 'short' ? 500 : 0,
    );
  }

  /// Pumps [screen] on its own, logged in, with the fake server behind it.
  Future<ProviderContainer> pumpScreen(
    WidgetTester tester,
    Widget screen,
    FakePaperTradingRepository fake,
  ) async {
    // The login token only exists after the session is restored (the real
    // app does this at start-up), so do it first.
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...paperWalletOverrides(trading: fake),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).restoreSession();
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(home: screen),
      ),
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  group('Orders', () {
    testWidgets('Pending lists a limit order with its held money and Cancel',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()..orders = [order(1)];
      await pumpScreen(tester, const OrdersScreen(), fake);

      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('Pending'), findsWidgets); // tab + status chip
      expect(
          find.textContaining('₹245.00 held until it fills'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Cancel'), findsOneWidget);
    });

    testWidgets('an empty tab says so', (WidgetTester tester) async {
      await pumpScreen(
          tester, const OrdersScreen(), FakePaperTradingRepository());
      expect(find.text('No pending orders'), findsOneWidget);
    });

    testWidgets('cancel: confirm dialog, row removed, snackbar',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()..orders = [order(1)];
      await pumpScreen(tester, const OrdersScreen(), fake);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      expect(find.text('Cancel this order?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel order'));
      await tester.pumpAndSettle();

      expect(fake.cancelCalls, 1);
      expect(find.text('Order cancelled.'), findsOneWidget);
      expect(find.text('RELIANCE'), findsNothing);
    });

    testWidgets('keeping the order cancels nothing',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()..orders = [order(1)];
      await pumpScreen(tester, const OrdersScreen(), fake);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep order'));
      await tester.pumpAndSettle();

      expect(fake.cancelCalls, 0);
      expect(find.text('RELIANCE'), findsOneWidget);
    });

    testWidgets('cancel_not_allowed says already filled and refreshes',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..orders = [order(1)]
        ..cancelError = const ApiException(
          statusCode: 422,
          message: 'This cannot be cancelled any more.',
          body: {'reason': 'cancel_not_allowed'},
        );
      await pumpScreen(tester, const OrdersScreen(), fake);
      final before = fake.orderStatusesAsked.length;

      await tester.tap(find.widgetWithText(OutlinedButton, 'Cancel'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Cancel order'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Already filled or closed'), findsOneWidget);
      expect(fake.orderStatusesAsked.length, greaterThan(before));
    });

    testWidgets('Rejected shows the reason in words; system orders get a badge',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..orders = [
          order(2,
              status: 'rejected',
              rejection: 'insufficient_funds',
              blocked: 0,
              type: OrderType.market,
              limitPrice: null),
          order(3,
              status: 'rejected',
              source: 'quarter_end',
              blocked: 0,
              rejection: 'market_closed'),
        ];
      await pumpScreen(tester, const OrdersScreen(), fake);
      await tapText(tester, 'Rejected');

      expect(find.text('Not enough available balance for this order.'),
          findsOneWidget);
      expect(find.text('Quarter end'), findsOneWidget);
    });

    testWidgets('a failed load shows Retry, which recovers',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..orders = [order(1)]
        ..listError =
            const ApiException(statusCode: 500, message: 'Server error');
      await pumpScreen(tester, const OrdersScreen(), fake);
      expect(find.text('Server error'), findsOneWidget);

      fake.listError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);
    });

    testWidgets('scrolling to the end loads the next page',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..pageSize = 5
        ..orders = [
          for (var i = 1; i <= 8; i++) order(i, symbol: 'SYM$i'),
        ];
      await pumpScreen(tester, const OrdersScreen(), fake);
      expect(find.text('SYM8'), findsNothing);

      for (var i = 0; i < 4; i++) {
        await tester.drag(find.byType(ListView).first, const Offset(0, -2000));
        await tester.pumpAndSettle();
      }
      expect(find.text('SYM8'), findsOneWidget);
    });
  });

  group('Portfolio', () {
    testWidgets('positions: totals, long/short tags, stale shows a dash',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [
            position(1, 'LONGCO'),
            position(2, 'SHORTCO', side: 'short', stale: true),
          ],
          totals: const PositionTotals(
            unrealizedPnl: 100,
            realizedPnl: 0,
            marginBlocked: 500,
          ),
        );
      await pumpScreen(tester, const PortfolioScreen(), fake);

      expect(find.text('LONGCO'), findsOneWidget);
      expect(find.text('LONG'), findsOneWidget);
      expect(find.text('SHORT'), findsOneWidget);
      expect(find.text('Unrealised P&L'), findsOneWidget);
      expect(find.text('+₹100.00'), findsOneWidget); // server total
      expect(find.text('P&L +₹57.00'), findsOneWidget);
      expect(find.text('P&L —'), findsOneWidget); // stale row
      expect(find.text('Margin blocked ₹500.00'), findsOneWidget);
    });

    testWidgets('no positions shows the empty state',
        (WidgetTester tester) async {
      await pumpScreen(
          tester, const PortfolioScreen(), FakePaperTradingRepository());
      expect(find.text('No open positions'), findsOneWidget);
    });

    testWidgets('Exit closes one position after a confirmation',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [position(1, 'LONGCO')],
          totals: const PositionTotals(),
        )
        ..squareOffResult = OrderResult(
          order: order(9, status: 'executed', type: OrderType.market),
          trade: const PaperTrade(
            id: 1,
            price: 260,
            quantity: 10,
            contractValue: 2600,
            charges: 0,
            cashEffect: 2600,
            realizedPnl: 100,
            positionEffect: 'close',
            netQuantityAfter: 0,
          ),
          wallet: const WalletBalances(
            balance: 1000100,
            blockedBalance: 0,
            availableBalance: 1000100,
          ),
        );
      await pumpScreen(tester, const PortfolioScreen(), fake);

      await tester.tap(find.widgetWithText(OutlinedButton, 'Exit'));
      await tester.pumpAndSettle();
      expect(find.text('Exit LONGCO?'), findsOneWidget);
      await tester.tap(find.widgetWithText(FilledButton, 'Exit position'));
      await tester.pumpAndSettle();

      expect(fake.squareOffClientIds.length, 1);
      expect(
          find.textContaining('LONGCO closed. P&L +₹100.00'), findsOneWidget);
    });

    testWidgets('a timed-out exit is retried with the SAME client_order_id',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [position(1, 'LONGCO')],
          totals: const PositionTotals(),
        )
        ..squareOffError = Exception('timeout');
      await pumpScreen(tester, const PortfolioScreen(), fake);

      Future<void> exit() async {
        await tester.tap(find.widgetWithText(OutlinedButton, 'Exit'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilledButton, 'Exit position'));
        await tester.pumpAndSettle();
      }

      await exit();
      expect(find.textContaining('Could not confirm'), findsOneWidget);
      fake.squareOffError = null; // network is back
      await tester.pump(const Duration(seconds: 5)); // snackbar goes away
      await exit();

      expect(fake.squareOffClientIds.length, 2);
      expect(fake.squareOffClientIds[0], fake.squareOffClientIds[1]);
    });

    testWidgets('square off all lists the positions that failed',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [position(1, 'AAA'), position(2, 'BBB')],
          totals: const PositionTotals(),
        )
        ..squareOffAllResult = SquareOffAllResult.fromJson({
          'results': [
            {
              'position_id': 1,
              'ok': true,
              'order': {
                'id': 1,
                'instrument_id': 1,
                'symbol': 'AAA',
                'segment': 'equity',
                'side': 'sell',
                'order_type': 'market',
                'quantity': 10,
                'status': 'executed',
                'source': 'user',
              },
            },
            {
              'position_id': 2,
              'ok': false,
              'reason': 'stale_price',
              'message': 'Live prices are paused. Please try again shortly.',
            },
          ],
          'wallet': {
            'balance': '1.00',
            'blocked_balance': '0.00',
            'available_balance': '1.00',
          },
        });
      await pumpScreen(tester, const PortfolioScreen(), fake);

      await tester.tap(find.widgetWithText(ChoiceChip, 'Equity'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Square off all'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Square off all'));
      await tester.pumpAndSettle();

      expect(fake.squareOffAllClientIds.length, 1);
      expect(find.text('Closed 1 of 2'), findsOneWidget);
      expect(
          find.textContaining('BBB: Live prices are paused'), findsOneWidget);
    });

    testWidgets('holdings list the shares with no Exit button',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..holdings = [position(1, 'OWNED')];
      await pumpScreen(tester, const PortfolioScreen(initialTab: 1), fake);

      expect(find.text('OWNED'), findsOneWidget);
      expect(find.widgetWithText(OutlinedButton, 'Exit'), findsNothing);
    });
  });

  group('when the admin switches equity off', () {
    testWidgets('open positions stay visible and can still be closed',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [position(1, 'LONGCO')],
          totals: const PositionTotals(),
        );
      // The server lists equity as disabled and closed ("disabled").
      final segments = FakeSegmentsRepository(
        info: SegmentsInfo(segments: [
          testSegment('equity', enabled: false, isOpen: false),
        ]),
      );
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(trading: fake, segments: segments),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: PortfolioScreen()),
        ),
      );
      await tester.pumpAndSettle();

      // Still listed, with an Exit button (closing is always allowed).
      expect(find.text('LONGCO'), findsOneWidget);
      await tester.tap(find.widgetWithText(OutlinedButton, 'Exit'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Exit position'));
      await tester.pumpAndSettle();

      expect(fake.squareOffClientIds.length, 1);
      expect(tester.takeException(), isNull);
    });
  });

  group('Trades', () {
    testWidgets('lists fills with cash effect, profit and system badge',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..trades = [
          const PaperTrade(
            id: 1,
            price: 2713.8,
            quantity: 1,
            contractValue: 2713.8,
            charges: 0,
            cashEffect: 2713.8,
            realizedPnl: -0.8,
            positionEffect: 'close',
            netQuantityAfter: 0,
            symbol: 'ADANIENT',
            side: 'sell',
            source: 'quarter_end',
          ),
        ];
      await pumpScreen(tester, const TradesScreen(), fake);

      expect(find.text('SELL ADANIENT'), findsOneWidget);
      expect(find.text('Closed'), findsOneWidget);
      expect(find.text('+₹2,713.80'), findsOneWidget);
      expect(find.text('-₹0.80'), findsOneWidget);
      expect(find.text('Quarter end'), findsOneWidget);
    });

    testWidgets('the date filter is sent to the server',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(trading: fake),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      final TradesFilter filter = (
        from: DateTime(2026, 11, 1),
        to: DateTime(2026, 11, 6),
      );
      container.listen(tradesProvider(filter), (_, __) {});
      // Let the (zero-delay) first load run before the test ends.
      await tester.pump(const Duration(milliseconds: 10));

      expect(fake.lastTradesFrom, DateTime(2026, 11, 1));
      expect(fake.lastTradesTo, DateTime(2026, 11, 6));
      // Dispose directly: closing a single listener schedules a delayed
      // clean-up timer that would still be pending when the test ends.
      container.dispose();
    });
  });

  group('Wallet and ledger', () {
    testWidgets('shows the breakdown and ledger rows with signs',
        (WidgetTester tester) async {
      final fake = FakePaperTradingRepository()
        ..ledger = [
          WalletTransaction(
            type: 'debit',
            amount: 2714.6,
            balanceAfter: 997285.4,
            referenceType: 'paper_trade',
            createdAt: DateTime(2026, 11, 23, 11, 46),
          ),
          WalletTransaction(
            type: 'credit',
            amount: 1000000,
            balanceAfter: 1000000,
            referenceType: 'subscription_payment',
            createdAt: DateTime(2026, 11, 21, 8, 52),
          ),
        ];
      final container = await pumpScreen(
        tester,
        const PaperWalletScreen(),
        fake,
      );
      await tester.pumpAndSettle();

      expect(find.text('Cash ledger'), findsOneWidget);
      expect(find.text('Quarter credit'), findsOneWidget);
      expect(find.text('+₹10,00,000.00'), findsOneWidget);
      expect(find.text('-₹2,714.60'), findsOneWidget);
      expect(find.text('Trade'), findsOneWidget);
    });

    testWidgets('tapping the Market balance card opens the wallet screen',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Available balance'));
      await tester.pumpAndSettle();
      expect(find.text('Cash ledger'), findsOneWidget);
    });
  });
}
