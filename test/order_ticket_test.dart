import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/trading/models/order_preview_model.dart';
import 'package:tfn/features/trading/models/paper_order_model.dart';
import 'package:tfn/features/trading/providers/order_availability_provider.dart';
import 'package:tfn/features/trading/providers/order_ticket_provider.dart';
import 'package:tfn/features/trading/utils/client_order_id.dart';
import 'package:tfn/features/trading/widgets/order_sheet.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'package:tfn/features/wallet/providers/paper_wallet_provider.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for the Phase 2 order ticket: preview, placing, refusals, and the
/// idempotency rules (one order per tap, a timeout retried with the same id).
void main() {
  final instrument = testEquity(101, 'RELIANCE');

  ApiException refusal(String reason, {int status = 422, Map? extra}) {
    final body = <String, dynamic>{
      'message': 'server text',
      'reason': reason,
      ...?extra?.cast<String, dynamic>(),
    };
    return ApiException(statusCode: status, message: 'server text', body: body);
  }

  /// Pumps the ticket for [instrument] and lets the first preview arrive.
  Future<ProviderContainer> pumpTicket(
    WidgetTester tester,
    FakePaperTradingRepository trading, {
    FakePaperWalletRepository? wallet,
  }) async {
    // The login token only exists after the session is restored (the real app
    // does this at start-up), so do it first and then open the ticket.
    final container = ProviderContainer(overrides: [
      ...loggedInAuthOverrides(),
      ...paperWalletOverrides(trading: trading, repository: wallet),
    ]);
    addTearDown(container.dispose);
    await container.read(authProvider.notifier).restoreSession();

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(body: OrderSheet(instrument: instrument)),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pumpAndSettle();
    return container;
  }

  OrderTicketArgs args() => (instrument: instrument, side: OrderSide.buy);

  Future<void> tapConfirm(WidgetTester tester,
      {String label = 'CONFIRM BUY'}) async {
    final button = find.widgetWithText(ElevatedButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pumpAndSettle();
  }

  VoidCallback? confirmOnPressed(WidgetTester tester) => tester
      .widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'CONFIRM BUY'))
      .onPressed;

  testWidgets('shows the server preview and enables Confirm',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository();
    await pumpTicket(tester, trading);

    expect(trading.previewCalls, 1);
    expect(find.text('Order value'), findsOneWidget);
    expect(find.text('₹2,500.00'), findsOneWidget);
    expect(find.text('₹9,97,500.00'), findsOneWidget); // available after
    expect(confirmOnPressed(tester), isNotNull);
  });

  testWidgets('a market buy: Confirm places one order and shows the result',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository();
    // The "server" reports the post-trade wallet when it is re-read, as the
    // real one does.
    final wallet = FakePaperWalletRepository(
      wallet: PaperWallet(
        balance: 999750,
        isActive: true,
        availableBalance: 999750,
        quarterEnd: DateTime.now().add(const Duration(days: 60)),
      ),
    );
    final container = await pumpTicket(tester, trading, wallet: wallet);
    // The wallet header state is loaded so applyBalances has something to
    // update.
    await container.read(paperWalletProvider.notifier).load();

    await tapConfirm(tester);

    expect(trading.placeCalls, 1);
    expect(find.text('Buy order executed'), findsOneWidget);
    expect(find.text('Executed price'), findsOneWidget);
    expect(find.text('₹250.00'), findsOneWidget);
    // The header money matches the server after the trade (applied from the
    // response, then confirmed by the quiet re-read).
    expect(
        container.read(paperWalletProvider).wallet!.availableBalance, 999750);
  });

  testWidgets('preview ok:false disables Confirm and explains why',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository(
      preview: const OrderPreview(ok: false, reason: 'market_closed'),
    );
    await pumpTicket(tester, trading);

    expect(find.text('The market is closed right now.'), findsOneWidget);
    expect(confirmOnPressed(tester), isNull);
    expect(find.text('—'), findsWidgets); // null figures show as a dash
  });

  testWidgets('an invalid limit price explains the tick size',
      (WidgetTester tester) async {
    // The server's preview refusal carries only the reason, so the message is
    // built from the share's own tick size (0.05 in the test share).
    final trading = FakePaperTradingRepository(
      preview: const OrderPreview(ok: false, reason: 'invalid_price'),
    );
    await pumpTicket(tester, trading);

    expect(find.text('Limit price must be in steps of ₹0.05.'), findsOneWidget);
    expect(confirmOnPressed(tester), isNull);
  });

  testWidgets('typing a quantity previews after the debounce, once',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository();
    await pumpTicket(tester, trading);
    final before = trading.previewCalls;

    await tester.enterText(find.widgetWithText(TextField, '1'), '5');
    await tester.enterText(find.widgetWithText(TextField, '5'), '50');
    // Nothing yet: still inside the 400 ms typing pause.
    await tester.pump(const Duration(milliseconds: 200));
    expect(trading.previewCalls, before);

    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(trading.previewCalls, before + 1);
  });

  testWidgets('a short sell shows the margin note',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository(
      preview: const OrderPreview(
        ok: true,
        priceUsed: 250,
        contractValue: 2500,
        charges: 0,
        cashRequired: 0,
        marginRequired: 500,
        availableBalance: 1000000,
        availableAfter: 1002000,
        willOpenShort: true,
      ),
    );
    await pumpTicket(tester, trading);

    expect(find.textContaining('opens a short position'), findsOneWidget);
    expect(find.text('Margin blocked'), findsOneWidget);
  });

  testWidgets('limit order: held-money note, then pending result, then cancel',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository()
      ..placeResult = FakePaperTradingRepository.pendingResult();
    await pumpTicket(tester, trading);

    await tester.tap(find.text('Limit'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(find.text('Limit price (₹)'), findsOneWidget);
    expect(find.textContaining('will be held until the order fills'),
        findsOneWidget);

    await tapConfirm(tester);
    expect(trading.lastOrderType, OrderType.limit);
    expect(trading.lastLimitPrice, '250.00');
    expect(find.textContaining('waiting for ₹245.00'), findsOneWidget);
    expect(find.text('Cancel order'), findsOneWidget);

    await tester.tap(find.text('Cancel order'));
    await tester.pumpAndSettle();
    expect(trading.cancelCalls, 1);
    expect(find.text('Order cancelled'), findsOneWidget);
    expect(find.text('Cancel order'), findsNothing);
  });

  testWidgets('a refusal shows a readable message and no result',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository()
      ..placeError = refusal('insufficient_funds',
          extra: {'required': '25000.00', 'available': '1000.00'});
    await pumpTicket(tester, trading);

    await tapConfirm(tester);

    expect(find.textContaining('₹25,000'), findsOneWidget);
    expect(find.textContaining('₹1,000'), findsOneWidget);
    expect(find.text('Buy order executed'), findsNothing);
  });

  testWidgets('limit_orders_disabled hides Limit and falls back to Market',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository()
      ..placeError = refusal('limit_orders_disabled');
    final container = await pumpTicket(tester, trading);

    await tester.tap(find.text('Limit'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    await tapConfirm(tester);

    expect(container.read(orderAvailabilityProvider).limitEnabled, isFalse);
    expect(find.text('Limit'), findsNothing);
    expect(find.text('Market'), findsNothing); // toggle gone entirely
    expect(container.read(orderTicketProvider(args())).orderType,
        OrderType.market);
  });

  testWidgets('segment_disabled (403) closes the ticket without an error',
      (WidgetTester tester) async {
    final trading = FakePaperTradingRepository()
      ..placeError = refusal('segment_disabled', status: 403);
    final container = await pumpTicket(tester, trading);

    await tapConfirm(tester);

    expect(container.read(orderTicketProvider(args())).segmentGone, isTrue);
    expect(find.textContaining('not available'), findsNothing);
  });

  group('idempotency', () {
    testWidgets('a double tap places only one order',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository();
      final container = await pumpTicket(tester, trading);
      final notifier = container.read(orderTicketProvider(args()).notifier);

      // Two submits in the same instant, like a fast double tap.
      final first = notifier.submit();
      final second = notifier.submit();
      await Future.wait([first, second]);
      await tester.pumpAndSettle();

      expect(trading.placeCalls, 1);
    });

    testWidgets('a timeout is retried with the SAME client_order_id',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository()
        ..placeError = Exception('timeout');
      await pumpTicket(tester, trading);

      await tapConfirm(tester);
      expect(
          find.textContaining('Could not confirm the order'), findsOneWidget);

      trading.placeError = null; // network is back
      await tapConfirm(tester);

      expect(trading.placeCalls, 2);
      expect(trading.placedClientIds[0], trading.placedClientIds[1]);
      expect(find.text('Buy order executed'), findsOneWidget);
    });

    testWidgets('changing an input starts a NEW client_order_id',
        (WidgetTester tester) async {
      final trading = FakePaperTradingRepository()
        ..placeError = Exception('timeout');
      await pumpTicket(tester, trading);
      await tapConfirm(tester);

      await tester.enterText(find.widgetWithText(TextField, '1'), '2');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      trading.placeError = null;
      await tapConfirm(tester);

      expect(trading.placedClientIds[0], isNot(trading.placedClientIds[1]));
    });
  });

  group('client order id', () {
    test('is a version-4 UUID and is different each time', () {
      final pattern = RegExp(
        r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
      );
      final a = newClientOrderId();
      final b = newClientOrderId();
      expect(pattern.hasMatch(a), isTrue);
      expect(pattern.hasMatch(b), isTrue);
      expect(a, isNot(b));
    });
  });
}
