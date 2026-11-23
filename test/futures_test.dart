import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/models/order_preview_model.dart';
import 'package:tfn/features/trading/models/order_rejection.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/models/paper_position_model.dart';
import 'package:tfn/features/trading/models/paper_trade_model.dart';
import 'package:tfn/features/trading/models/position_closed_model.dart';
import 'package:tfn/features/trading/models/underlying_model.dart';
import 'package:tfn/features/trading/repository/instruments_repository.dart';
import 'package:tfn/features/trading/repository/paper_trading_repository.dart';
import 'package:tfn/features/trading/screens/portfolio_screen.dart';
import 'package:tfn/features/trading/utils/futures_expiry.dart';
import 'package:tfn/features/trading/widgets/order_sheet.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'package:tfn/features/wallet/widgets/account_status_banners.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_chart.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_reverb.dart';

/// Tests for Phase 3 (Futures): the models, the browse flow (underlying →
/// expiry → contract), the lots order ticket, margin/risk on positions, the
/// account banners, and the "position closed by the system" notice.
void main() {
  const nifty = Underlying(
    id: 1,
    name: 'NIFTY',
    kind: 'index',
    futuresExpiries: ['2026-11-26', '2026-12-29'],
  );
  const reliance = Underlying(
    id: 2,
    name: 'RELIANCE',
    kind: 'stock',
    futuresExpiries: ['2026-12-29'],
  );

  /// The user channel the app listens on (the fake user's id is 1).
  const userChannel = 'paper-trading.user.1';

  group('models', () {
    test('Underlying reads the expiries of futures', () {
      final u = Underlying.fromJson({
        'id': 1,
        'name': 'NIFTY',
        'kind': 'index',
        'exchange': 'NSE',
        'spot_instrument_id': null,
        'expiries': {
          'futures': ['2026-11-26', '2026-12-29'],
          'options': [],
        },
      });
      expect(u.name, 'NIFTY');
      expect(u.isIndex, isTrue);
      expect(u.futuresExpiries, ['2026-11-26', '2026-12-29']);
    });

    test('a futures contract keeps expiry, lot size and open interest', () {
      final i = Instrument.fromApi({
        'id': 5521,
        'segment': 'futures',
        'instrument_type': 'FUT',
        'symbol': 'NIFTY26NOVFUT',
        'name': 'NIFTY 26 NOV FUT',
        'underlying': 'NIFTY',
        'expiry_date': '2026-11-26',
        'lot_size': 75,
        'tick_size': '0.05',
        'is_tradable': true,
        'price': {'ltp': '24510.00', 'change': '60.00', 'oi': 987654},
      });
      expect(i.segment, MarketSegment.futures);
      expect(i.lotSize, 75);
      expect(i.expiryDate, '2026-11-26');
      expect(i.underlying, 'NIFTY');
      expect(i.openInterest, 987654);
      // A live tick must not lose the contract fields.
      final live = i.withLive(null);
      expect(live.expiryDate, '2026-11-26');
    });

    test('a position row carries the account risk', () {
      final p = PaperPosition.fromJson({
        'id': 301,
        'instrument_id': 5521,
        'symbol': 'NIFTY26NOVFUT',
        'segment': 'futures',
        'side': 'long',
        'net_quantity': 75,
        'average_price': '24510.00',
        'margin_blocked': '275737.50',
        'liquidation_risk': 'warning',
      });
      expect(p.liquidationRisk, 'warning');
      expect(p.isMargin, isTrue);
      // A long share has no margin and no risk.
      final share = PaperPosition.fromJson({
        'id': 1,
        'segment': 'equity',
        'net_quantity': 10,
        'average_price': '250.00',
        'liquidation_risk': null,
      });
      expect(share.isMargin, isFalse);
      expect(share.liquidationRisk, isNull);
    });

    test('the wallet reads maintenance_status; a missing key is null', () {
      final w = PaperWallet.fromJson({
        'balance': 1000000,
        'is_active': true,
        'margin_used': '275737.50',
        'maintenance_status': 'critical',
      });
      expect(w.maintenanceStatus, 'critical');
      expect(w.hasRiskWarning, isTrue);
      expect(w.marginUsed, 275737.50);

      final old = PaperWallet.fromJson({'balance': 1000, 'is_active': true});
      expect(old.maintenanceStatus, isNull);
      expect(old.hasRiskWarning, isFalse);
    });

    test('a negative balance locks the account to closing only', () {
      expect(const PaperWallet(balance: -500, isActive: true).isCashLocked,
          isTrue);
      expect(
          const PaperWallet(balance: 0, isActive: true).isCashLocked, isFalse);
    });

    test('the position.closed event becomes a notice', () {
      final n = PositionClosedNotice.fromJson({
        'reason': 'auto_square_off',
        'instrument_id': 5521,
        'symbol': 'NIFTY26NOVFUT',
        'quantity': 75,
        'price': '22000.00',
        'realized_pnl': '-188250.00',
        'trade_id': 9100,
        'message': 'Position closed: margin threshold reached.',
      });
      expect(n.symbol, 'NIFTY26NOVFUT');
      expect(n.quantity, 75);
      expect(n.price, 22000);
      expect(n.realizedPnl, -188250);
      expect(n.tradeId, 9100);
      expect(n.title, 'Position squared off');
    });

    test('a trade from the list becomes the same kind of notice', () {
      final n = PositionClosedNotice.fromTrade(const PaperTrade(
        id: 9101,
        price: 24610,
        quantity: 75,
        contractValue: 1845750,
        charges: 0,
        cashEffect: 7500,
        positionEffect: 'close',
        netQuantityAfter: 0,
        realizedPnl: 7500,
        symbol: 'NIFTY26NOVFUT',
        source: 'expiry',
      ));
      expect(n.reason, 'expiry');
      expect(n.title, 'Contract expired');
      expect(n.message, contains('expired'));
      expect(n.realizedPnl, 7500);
    });
  });

  group('expiry helpers', () {
    test('labels', () {
      expect(expiryLabel('2026-11-26'), '26 Nov 2026');
      expect(expiryShortLabel('2026-11-26'), '26 Nov');
      expect(expiryLabel(null), '—');
    });

    test('the expiry-day note starts at the cut-off, only on expiry day', () {
      String? note(DateTime now, {String expiry = '2026-11-26'}) =>
          expiryDayNote(expiry: expiry, now: now, closeTime: '15:30');
      // 14:59: still open for new positions.
      expect(note(DateTime(2026, 11, 26, 14, 59)), isNull);
      // 15:00: closing only.
      expect(note(DateTime(2026, 11, 26, 15, 0)),
          'Only closing orders until 15:30');
      // Another day: nothing to say.
      expect(note(DateTime(2026, 11, 25, 15, 10)), isNull);
      expect(
          note(DateTime(2026, 11, 26, 15, 10), expiry: '2026-12-29'), isNull);
    });
  });

  group('order refusals', () {
    test('a limit in contracts is explained in lots', () {
      expect(
        OrderRejection.messageForReason('exceeds_max_order_size', {
          'max_quantity': 3750,
          'instrument_lot_size': 75,
        }),
        'The largest order allowed is 50 lots (3750 contracts).',
      );
      // A share keeps the plain wording.
      expect(
        OrderRejection.messageForReason(
            'exceeds_freeze_quantity', {'max_quantity': 1800}),
        'The largest order allowed is 1800.',
      );
    });

    test('expiry cut-off and expired contracts have plain messages', () {
      expect(OrderRejection.messageForReason('expiry_cutoff_passed'),
          contains('still close'));
      expect(OrderRejection.messageForReason('contract_expired'),
          'This contract has expired.');
    });
  });

  group('requests', () {
    test('underlyings and contracts are asked for with the right filters',
        () async {
      final seen = <http.Request>[];
      final repo = ApiInstrumentsRepository(ApiClient(
        client: MockClient((request) async {
          seen.add(request);
          if (request.url.path.endsWith('/underlyings')) {
            return http.Response(
                jsonEncode({
                  'underlyings': [
                    {
                      'id': 1,
                      'name': 'NIFTY',
                      'kind': 'index',
                      'expiries': {
                        'futures': ['2026-11-26']
                      },
                    }
                  ]
                }),
                200);
          }
          return http.Response(
              jsonEncode({'data': [], 'links': {}, 'meta': {}}), 200);
        }),
      ));

      final list = await repo.fetchUnderlyings(token: 't', segment: 'futures');
      expect(list.single.name, 'NIFTY');
      expect(seen.first.url.queryParameters['segment'], 'futures');

      await repo.fetchInstruments(
        token: 't',
        segment: 'futures',
        underlying: 'NIFTY',
        expiry: '2026-11-26',
        type: 'FUT',
      );
      final q = seen.last.url.queryParameters;
      expect(q['segment'], 'futures');
      expect(q['underlying'], 'NIFTY');
      expect(q['expiry'], '2026-11-26');
      expect(q['type'], 'FUT');
    });

    test('a futures order sends lots, a share order sends quantity', () async {
      final bodies = <Map<String, dynamic>>[];
      final repo = ApiPaperTradingRepository(ApiClient(
        client: MockClient((request) async {
          bodies.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(
              jsonEncode({
                'instrument_id': 5521,
                'ok': true,
                'reason': null,
              }),
              200);
        }),
      ));
      await repo.previewOrder(
        token: 't',
        instrumentId: 5521,
        side: OrderSide.buy,
        quantity: 2,
        orderType: OrderType.market,
        inLots: true,
      );
      await repo.previewOrder(
        token: 't',
        instrumentId: 101,
        side: OrderSide.buy,
        quantity: 2,
        orderType: OrderType.market,
      );
      expect(bodies[0]['lots'], 2);
      expect(bodies[0].containsKey('quantity'), isFalse);
      expect(bodies[1]['quantity'], 2);
      expect(bodies[1].containsKey('lots'), isFalse);
    });
  });

  group('browsing futures', () {
    Future<FakeInstrumentsRepository> openFutures(
      WidgetTester tester, {
      List<Underlying>? underlyings,
      List<Instrument>? contracts,
      Object? error,
      FakeChartRepository? chart,
    }) async {
      final fake = FakeInstrumentsRepository(instruments: contracts ?? [])
        ..underlyings = underlyings ?? [nifty, reliance]
        ..error = error;
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(instruments: fake, chart: chart),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Futures'));
      await tester.pumpAndSettle();
      return fake;
    }

    testWidgets('the tab lists underlyings with their next expiry',
        (WidgetTester tester) async {
      await openFutures(tester);
      expect(find.text('NIFTY'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.textContaining('Next expiry 26 Nov'), findsOneWidget);
      expect(find.text('INDEX'), findsOneWidget);
      expect(find.text('STOCK'), findsOneWidget);
    });

    testWidgets('no underlyings says so', (WidgetTester tester) async {
      await openFutures(tester, underlyings: []);
      expect(find.text('No futures available.'), findsOneWidget);
    });

    testWidgets('a switched-off segment is a calm note with no Retry',
        (WidgetTester tester) async {
      await openFutures(
        tester,
        error: const ApiException(
          statusCode: 403,
          message: 'x',
          body: {'reason': 'segment_disabled'},
        ),
      );
      expect(find.text('Futures are not available right now.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('underlying → expiry chips → contract → detail',
        (WidgetTester tester) async {
      final fake = await openFutures(
        tester,
        contracts: [
          testFuture(5521, 'NIFTY26NOVFUT'),
          testFuture(5522, 'NIFTY26DECFUT', price: 24600, expiry: '2026-12-29'),
        ],
      );

      await tester.tap(find.text('NIFTY'));
      await tester.pumpAndSettle();
      // The nearest expiry is chosen first, as FUT contracts of NIFTY.
      expect(fake.lastUnderlying, 'NIFTY');
      expect(fake.lastExpiry, '2026-11-26');
      expect(fake.lastType, 'FUT');
      expect(find.text('26 Nov 2026'), findsOneWidget); // chip
      expect(find.text('29 Dec 2026'), findsOneWidget); // chip
      expect(find.text('NIFTY26NOVFUT'), findsOneWidget);
      expect(find.text('NIFTY26DECFUT'), findsNothing);

      // Another expiry chip loads that expiry's contract.
      await tester.tap(find.text('29 Dec 2026'));
      await tester.pumpAndSettle();
      expect(fake.lastExpiry, '2026-12-29');
      expect(find.text('NIFTY26DECFUT'), findsOneWidget);

      // The contract opens the normal detail, with expiry and lot size.
      await tester.tap(find.text('NIFTY26DECFUT'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Expiry 29 Dec 2026'), findsOneWidget);
      expect(find.textContaining('1 lot = 75 units'), findsOneWidget);
      expect(find.textContaining('OI 987654'), findsOneWidget);
    });
  });

  group('the lots order ticket', () {
    final future = testFuture(5521, 'NIFTY26NOVFUT');

    OrderPreview marginPreview({
      bool ok = true,
      String? reason,
      bool willOpenShort = false,
    }) {
      return OrderPreview(
        ok: ok,
        reason: reason,
        priceUsed: 24510,
        contractValue: 1838250,
        charges: 0,
        cashRequired: 0,
        marginRequired: 275737.50,
        availableBalance: 1000000,
        availableAfter: 724262.50,
        willOpenShort: willOpenShort,
      );
    }

    Future<void> pumpTicket(
      WidgetTester tester,
      FakePaperTradingRepository trading, {
      bool buy = true,
    }) async {
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(trading: trading),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: Scaffold(
              body: OrderSheet(instrument: future, initialIsBuy: buy),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pumpAndSettle();
    }

    testWidgets('counts lots, explains the lot size and sends lots',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository(preview: marginPreview());
      await pumpTicket(tester, trading);

      expect(find.text('Lots'), findsOneWidget);
      expect(find.text('Quantity (shares)'), findsNothing);
      expect(find.text('1 lot = 75 units'), findsOneWidget);
      // The first preview asked for 1 LOT, not 1 share.
      expect(trading.lastInLots, isTrue);
      expect(trading.lastQuantity, 1);

      // The + button adds a lot and the line adds up the units.
      await tester.tap(find.byTooltip('More lots'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('2 lots = 150 units  ·  1 lot = 75'), findsOneWidget);
      expect(trading.lastQuantity, 2);

      // − never goes below one lot.
      await tester.tap(find.byTooltip('Fewer lots'));
      await tester.tap(find.byTooltip('Fewer lots'));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(trading.lastQuantity, 1);
    });

    testWidgets('margin is the main cost, cash is only charges',
        (WidgetTester tester) async {
      await pumpTicket(
          tester, FakePaperTradingRepository(preview: marginPreview()));
      expect(find.text('Contract value'), findsOneWidget);
      expect(find.text('₹18,38,250.00'), findsOneWidget);
      expect(find.text('Margin required'), findsOneWidget);
      expect(find.text('₹2,75,737.50'), findsWidgets);
      expect(find.text('Charges'), findsOneWidget);
      expect(
          find.textContaining('Margin is blocked, not spent'), findsOneWidget);
    });

    testWidgets('a sell that leaves you short says so',
        (WidgetTester tester) async {
      await pumpTicket(
        tester,
        FakePaperTradingRepository(preview: marginPreview(willOpenShort: true)),
        buy: false,
      );
      expect(
          find.textContaining('This opens a short position'), findsOneWidget);
    });

    testWidgets('confirm places the order in lots',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository(preview: marginPreview());
      await pumpTicket(tester, trading);
      final confirm = find.widgetWithText(ElevatedButton, 'CONFIRM BUY');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(trading.placeCalls, 1);
      expect(trading.lastInLots, isTrue);
      expect(trading.lastQuantity, 1);
    });

    testWidgets('an expiry cut-off preview blocks Confirm with a reason',
        (WidgetTester tester) async {
      await pumpTicket(
        tester,
        FakePaperTradingRepository(
          preview: marginPreview(ok: false, reason: 'expiry_cutoff_passed'),
        ),
      );
      expect(find.textContaining('can no longer be opened'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'CONFIRM BUY'))
            .onPressed,
        isNull,
      );
    });

    testWidgets('an over-large order shows the limit in lots',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository(preview: marginPreview())
        ..placeError = const ApiException(
          statusCode: 422,
          message: 'server text',
          body: {
            'message': 'server text',
            'reason': 'exceeds_max_order_size',
            'max_quantity': 3750,
          },
        );
      await pumpTicket(tester, trading);
      final confirm = find.widgetWithText(ElevatedButton, 'CONFIRM BUY');
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect(
          find.text('The largest order allowed is 50 lots (3750 contracts).'),
          findsOneWidget);
    });
  });

  group('positions', () {
    PaperPosition futuresPosition({
      int qty = 150,
      String side = 'long',
      String? risk = 'warning',
      double margin = 275737.50,
    }) {
      return PaperPosition(
        id: 301,
        instrumentId: 5521,
        symbol: 'NIFTY26NOVFUT',
        segment: 'futures',
        side: side,
        netQuantity: side == 'short' ? -qty : qty,
        averagePrice: 24510,
        ltp: 23100,
        marginBlocked: margin,
        unrealizedPnl: -105750,
        liquidationRisk: risk,
      );
    }

    Future<void> openPositions(
      WidgetTester tester,
      PaperPosition position,
    ) async {
      final trading = FakePaperTradingRepository()
        ..positionsResult = PositionsResult(
          positions: [position],
          totals: const PositionTotals(marginBlocked: 275737.50),
        );
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(
          trading: trading,
          chart: FakeChartRepository()..lotSize = 75,
        ),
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
    }

    testWidgets('a futures row shows lots, margin and the risk badge',
        (WidgetTester tester) async {
      await openPositions(tester, futuresPosition());
      expect(find.text('2 lots (150)'), findsOneWidget);
      expect(find.text('Margin blocked ₹2,75,737.50'), findsOneWidget);
      expect(find.text('Risk: warning'), findsOneWidget);
      expect(find.text('LONG'), findsOneWidget);
    });

    testWidgets('a short future reads as lots too',
        (WidgetTester tester) async {
      await openPositions(tester, futuresPosition(qty: 75, side: 'short'));
      expect(find.text('1 lot (75)'), findsOneWidget);
      expect(find.text('SHORT'), findsOneWidget);
    });

    testWidgets('risk ok has words', (WidgetTester tester) async {
      await openPositions(tester, futuresPosition(risk: 'ok'));
      expect(find.text('Risk OK'), findsOneWidget);
    });

    testWidgets('risk critical has words', (WidgetTester tester) async {
      await openPositions(tester, futuresPosition(risk: 'critical'));
      expect(find.text('Risk: critical'), findsOneWidget);
    });

    // null on a margin row = some price is stale: grey "unknown", never "fine".
    testWidgets('unknown risk is never shown as fine',
        (WidgetTester tester) async {
      await openPositions(tester, futuresPosition(risk: null));
      expect(find.text('Risk unknown (prices paused)'), findsOneWidget);
      expect(find.text('Risk OK'), findsNothing);
    });

    testWidgets('a long share row has no risk badge',
        (WidgetTester tester) async {
      await openPositions(
        tester,
        const PaperPosition(
          id: 1,
          instrumentId: 101,
          symbol: 'RELIANCE',
          segment: 'equity',
          side: 'long',
          netQuantity: 10,
          averagePrice: 250,
        ),
      );
      expect(find.textContaining('Risk'), findsNothing);
      expect(find.text('10'), findsOneWidget);
    });
  });

  group('account banners', () {
    Future<void> show(WidgetTester tester, PaperWallet wallet) {
      return tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: AccountStatusBanners(wallet: wallet, onOpenPositions: () {}),
        ),
      ));
    }

    testWidgets('warning and critical show a banner with a link',
        (WidgetTester tester) async {
      await show(
          tester,
          const PaperWallet(
              balance: 1, isActive: true, maintenanceStatus: 'warning'));
      expect(find.textContaining('Warning:'), findsOneWidget);
      expect(find.text('View positions'), findsOneWidget);

      await show(
          tester,
          const PaperWallet(
              balance: 1, isActive: true, maintenanceStatus: 'critical'));
      expect(find.textContaining('Critical:'), findsOneWidget);
    });

    testWidgets('ok or unknown shows nothing', (WidgetTester tester) async {
      await show(
          tester,
          const PaperWallet(
              balance: 1, isActive: true, maintenanceStatus: 'ok'));
      expect(find.byType(Container), findsNothing);
      await show(tester, const PaperWallet(balance: 1, isActive: true));
      expect(find.byType(Container), findsNothing);
    });

    testWidgets('a negative balance shows the closing-only banner',
        (WidgetTester tester) async {
      await show(tester, const PaperWallet(balance: -500, isActive: true));
      expect(
        find.textContaining('can only close positions until the balance is '),
        findsOneWidget,
      );
    });
  });

  group('in the app', () {
    Future<void> openMarket(
      WidgetTester tester, {
      FakePaperWalletRepository? wallet,
      FakePaperTradingRepository? trading,
      FakeReverbSocketService? socket,
      FakeSeenTradeStorage? seen,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(
              repository: wallet,
              trading: trading,
              socket: socket,
              seenTrades: seen,
            ),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
    }

    PaperTrade systemTrade(int id, String source) => PaperTrade(
          id: id,
          price: 22000,
          quantity: 75,
          contractValue: 1650000,
          charges: 0,
          cashEffect: -188250,
          positionEffect: 'close',
          netQuantityAfter: 0,
          realizedPnl: -188250,
          symbol: 'NIFTY26NOVFUT',
          source: source,
        );

    testWidgets('the Market header shows margin used and a risk banner',
        (WidgetTester tester) async {
      final wallet = FakePaperWalletRepository()
        ..wallet = PaperWallet(
          balance: 724262.50,
          isActive: true,
          quarterStart: DateTime.now().subtract(const Duration(days: 30)),
          quarterEnd: DateTime.now().add(const Duration(days: 60)),
          availableBalance: 724262.50,
          marginUsed: 275737.50,
          maintenanceStatus: 'critical',
        );
      await openMarket(tester, wallet: wallet);
      expect(find.text('Margin used ₹2,75,738'), findsOneWidget);
      expect(find.textContaining('Critical:'), findsOneWidget);

      // The banner's link opens the portfolio.
      await tester.tap(find.text('View positions'));
      await tester.pumpAndSettle();
      expect(find.byType(PortfolioScreen), findsOneWidget);
    });

    testWidgets('a live position.closed event shows the notice until dismissed',
        (WidgetTester tester) async {
      final socket = FakeReverbSocketService();
      final seen = FakeSeenTradeStorage(initial: {1: 100});
      await openMarket(tester, socket: socket, seen: seen);
      expect(find.text('Position squared off'), findsNothing);

      socket.emit(userChannel, 'position.closed', {
        'reason': 'auto_square_off',
        'instrument_id': 5521,
        'symbol': 'NIFTY26NOVFUT',
        'quantity': 75,
        'price': '22000.00',
        'realized_pnl': '-188250.00',
        'trade_id': 9100,
        'message': 'Position closed: margin threshold reached.',
      });
      await tester.pump();
      await tester.pump();

      expect(find.text('Position squared off'), findsOneWidget);
      expect(find.text('Position closed: margin threshold reached.'),
          findsWidgets);
      expect(find.textContaining('NIFTY26NOVFUT  ·  75 contracts'),
          findsOneWidget);
      expect(find.textContaining('-₹1,88,250.00'), findsOneWidget);
      // The trade id is remembered so it is not shown again on the next open.
      expect(seen.saved[1], 9100);

      // The same event delivered twice shows once.
      socket.emit(userChannel, 'position.closed', {
        'reason': 'auto_square_off',
        'symbol': 'NIFTY26NOVFUT',
        'quantity': 75,
        'trade_id': 9100,
      });
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('more)'), findsNothing);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(find.text('Position squared off'), findsNothing);
    });

    testWidgets('a close that happened while offline is shown on open',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository()
        ..trades = [
          systemTrade(8000, 'auto_square_off'), // already seen
          systemTrade(9100, 'auto_square_off'), // new
        ];
      await openMarket(
        tester,
        trading: trading,
        seen: FakeSeenTradeStorage(initial: {1: 9000}),
      );
      // Both system sources were checked.
      expect(trading.sourcesAsked, containsAll(['auto_square_off', 'expiry']));
      expect(find.text('Position squared off'), findsOneWidget);
      // Only the new one: nothing more is hiding behind it.
      expect(find.textContaining('more)'), findsNothing);
    });

    testWidgets('the first ever check sets a baseline and shows nothing',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository()
        ..trades = [systemTrade(9100, 'expiry')];
      final seen = FakeSeenTradeStorage();
      await openMarket(tester, trading: trading, seen: seen);
      expect(find.text('Contract expired'), findsNothing);
      expect(seen.saved[1], 9100);
    });

    testWidgets('cash locked: Buy is off, Sell stays on',
        (WidgetTester tester) async {
      final wallet = FakePaperWalletRepository()
        ..wallet = PaperWallet(
          balance: -500,
          isActive: true,
          quarterStart: DateTime.now().subtract(const Duration(days: 30)),
          quarterEnd: DateTime.now().add(const Duration(days: 60)),
        );
      final instruments = FakeInstrumentsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(
                repository: wallet, instruments: instruments),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      // The banner shows on the Market tab...
      expect(
        find.textContaining('can only close positions until the balance is '),
        findsOneWidget,
      );
      // ...and a new share's Buy is disabled while Sell can still close.
      await tester.tap(find.text('Equity'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, 'RELIANCE').first);
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'BUY'))
            .onPressed,
        isNull,
      );
      expect(
        tester
            .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'SELL'))
            .onPressed,
        isNotNull,
      );
    });
  });
}
