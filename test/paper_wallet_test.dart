import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/core/payments/razorpay_checkout_service.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/wallet/models/paper_wallet_model.dart';
import 'package:tfn/features/wallet/models/subscription_order_model.dart';
import 'package:tfn/features/wallet/widgets/wallet_summary_card.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_payments.dart';

/// Tests for the Phase 1 Paper Trading gate: wallet parsing, the Market-tab
/// gate (loading / error / inactive / expired / active) and the
/// subscribe → pay → verify flow, including the "network died during verify"
/// retry that must never subscribe twice.
void main() {
  group('models', () {
    test('PaperWallet parses an active wallet with an integer balance', () {
      final wallet = PaperWallet.fromJson({
        'balance': 100000, // JSON number without a decimal point
        'is_active': true,
        'quarter_start_date': '2026-11-04T04:30:00+00:00',
        'quarter_end_date': '2099-02-02T04:30:00+00:00',
      });
      expect(wallet.balance, 100000);
      expect(wallet.isActive, isTrue);
      expect(wallet.isExpired, isFalse);
      expect(wallet.daysLeft, greaterThan(0));
    });

    test('PaperWallet handles the "no wallet row" answer', () {
      final wallet = PaperWallet.fromJson({
        'balance': 0,
        'is_active': false,
        'quarter_start_date': null,
        'quarter_end_date': null,
      });
      expect(wallet.isActive, isFalse);
      expect(wallet.isExpired, isFalse); // never subscribed, so not "expired"
      expect(wallet.daysLeft, 0);
    });

    test('PaperWallet is expired when inactive with a past end date', () {
      final wallet = PaperWallet.fromJson({
        'balance': 0,
        'is_active': false,
        'quarter_start_date': '2020-01-01T00:00:00Z',
        'quarter_end_date': '2020-04-01T00:00:00Z',
      });
      expect(wallet.isExpired, isTrue);
      expect(wallet.daysLeft, 0);
    });

    test('WalletSummaryCard.expiryLabel words the remaining days', () {
      expect(WalletSummaryCard.expiryLabel(0), 'Expires today');
      expect(WalletSummaryCard.expiryLabel(1), 'Expires tomorrow');
      expect(WalletSummaryCard.expiryLabel(12), 'Expires in 12 days');
    });

    test('SubscriptionOrder converts rupees to paise', () {
      final order = SubscriptionOrder.fromJson({
        'payment_id': 42,
        'order_id': 'order_x',
        'amount': 999, // JSON number
        'currency': 'INR',
        'key': 'rzp_test',
      });
      expect(order.amountInPaise, 99900);
      expect(order.paymentId, 42);
    });
  });

  /// Pumps the whole app (logged in) and opens the Market tab.
  Future<void> openMarketTab(
    WidgetTester tester,
    FakePaperWalletRepository repository, {
    FakeRazorpayCheckoutService? checkout,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...paperWalletOverrides(repository: repository),
          if (checkout != null)
            razorpayCheckoutServiceProvider.overrideWithValue(checkout),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
    await tester.pumpAndSettle();
  }

  testWidgets('active wallet: Market opens straight away',
      (WidgetTester tester) async {
    await openMarketTab(tester, FakePaperWalletRepository());
    expect(find.text('Start paper trading'), findsNothing);
    expect(find.text('Watchlist'), findsWidgets);

    // The wallet card above the tabs shows the balance (Indian grouping) and
    // the quarter's expiry.
    expect(find.text('Available balance'), findsOneWidget);
    expect(find.text('₹1,00,000'), findsOneWidget);
    expect(find.textContaining('Expires in'), findsOneWidget);
  });

  testWidgets('no wallet: the gate asks the user to subscribe',
      (WidgetTester tester) async {
    await openMarketTab(
      tester,
      FakePaperWalletRepository(wallet: PaperWallet.none),
    );
    expect(find.text('Start paper trading'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Subscribe'), findsOneWidget);
    expect(find.text('Watchlist'), findsNothing);
  });

  testWidgets('expired wallet: the gate offers Renew',
      (WidgetTester tester) async {
    await openMarketTab(
      tester,
      FakePaperWalletRepository(wallet: expiredTestWallet()),
    );
    expect(find.text('Your quarter has ended'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Renew'), findsOneWidget);
  });

  testWidgets('wallet load fails: message with Retry, then recovers',
      (WidgetTester tester) async {
    final repository = FakePaperWalletRepository()
      ..fetchError = const ApiException(statusCode: 500, message: 'Boom');
    await openMarketTab(tester, repository);
    expect(find.text('Boom'), findsOneWidget);

    repository.fetchError = null;
    await tester.tap(find.widgetWithText(OutlinedButton, 'Retry'));
    await tester.pumpAndSettle();
    expect(find.text('Boom'), findsNothing);
    expect(find.text('Watchlist'), findsWidgets);
  });

  testWidgets('subscribe: order → checkout → verify → Market opens',
      (WidgetTester tester) async {
    final repository = FakePaperWalletRepository(wallet: PaperWallet.none);
    final checkout = FakeRazorpayCheckoutService();
    await openMarketTab(tester, repository, checkout: checkout);

    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();
    expect(find.text('Learn trading risk-free'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();

    // Checkout got the backend order, with rupees converted to paise.
    expect(checkout.lastOrderId, 'order_test123');
    expect(checkout.lastKeyId, 'rzp_test_key');
    expect(checkout.lastAmountInPaise, 99900);
    expect(repository.subscribeCalls, 1);
    expect(repository.verifyCalls, 1);

    // The subscribe page closed itself and the Market tab is now open.
    expect(find.text('Learn trading risk-free'), findsNothing);
    expect(find.text('Start paper trading'), findsNothing);
    expect(find.text('Watchlist'), findsWidgets);
  });

  testWidgets('closing the payment sheet is not an error',
      (WidgetTester tester) async {
    final repository = FakePaperWalletRepository(wallet: PaperWallet.none);
    final checkout = FakeRazorpayCheckoutService()
      ..nextResult = const RazorpayCheckoutResult.cancelled();
    await openMarketTab(tester, repository, checkout: checkout);

    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();

    // Still on the subscribe page, no error box, nothing verified.
    expect(find.text('Learn trading risk-free'), findsOneWidget);
    expect(find.textContaining('Payment failed'), findsNothing);
    expect(repository.verifyCalls, 0);
    expect(find.widgetWithText(FilledButton, 'Subscribe'), findsOneWidget);
  });

  testWidgets(
      'network dies during verify: Retry re-verifies, never re-subscribes',
      (WidgetTester tester) async {
    final repository = FakePaperWalletRepository(wallet: PaperWallet.none)
      ..verifyError = Exception('socket closed');
    final checkout = FakeRazorpayCheckoutService();
    await openMarketTab(tester, repository, checkout: checkout);

    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Subscribe'));
    await tester.pumpAndSettle();

    // The user paid, but verify never reached the server.
    expect(find.textContaining('will not be charged again'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Retry'), findsOneWidget);
    expect(repository.subscribeCalls, 1);
    expect(repository.verifyCalls, 1);

    // The network comes back: Retry verifies the SAME payment.
    repository.verifyError = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Retry'));
    await tester.pumpAndSettle();

    expect(repository.subscribeCalls, 1, reason: 'must not charge twice');
    expect(repository.verifyCalls, 2);
    expect(find.text('Watchlist'), findsWidgets);
  });
}
