import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/providers/trading_enabled_provider.dart';
import 'package:tfn/features/trading/widgets/instrument_list_item.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_wallet.dart';

/// Automated widget test for the Phase 1 Market tab: the Watchlist/Futures/
/// Options/IPOs/Commodity sub-tabs, shared search bar, watchlist star
/// toggle, pinned Orders/Portfolio buttons, and both the order entry flow
/// (Futures/Options/Commodity) and the separate IPO Apply flow.
void main() {
  testWidgets(
    'Market tab sub-tabs, search, watchlist toggle, order flow, and IPO apply flow all work',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(),
            // Phase 2 behaviour: Buy/Sell enabled so the order sheet is testable.
            tradingEnabledProvider.overrideWith((ref) => true),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open the Market screen from its bottom-nav tab — defaults to the
      // Watchlist sub-tab, seeded with a few default symbols.
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      expect(find.text('NIFTY24DECFUT'), findsOneWidget);
      expect(find.text('GOLD24DECFUT'), findsOneWidget);
      expect(find.text('NIFTY24DEC24000CE'), findsOneWidget);

      // 2. Switch to the Futures sub-tab.
      await tester.tap(find.text('Futures'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE24DECFUT'), findsOneWidget);
      expect(find.text('SBIN24DECFUT'), findsOneWidget);

      // 3. The shared search bar filters whichever sub-tab is active.
      await tester.enterText(find.byType(TextField), 'SBIN');
      await tester.pumpAndSettle();
      expect(find.text('SBIN24DECFUT'), findsOneWidget);
      expect(find.text('RELIANCE24DECFUT'), findsNothing);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE24DECFUT'), findsOneWidget);

      // 4. Star an instrument to add it to the watchlist, then verify it
      // shows up under the Watchlist sub-tab.
      final relianceCard =
          find.widgetWithText(InstrumentListItem, 'RELIANCE24DECFUT');
      final starIcon = find.descendant(
        of: relianceCard,
        matching: find.byIcon(Icons.star_border_rounded),
      );
      expect(starIcon, findsOneWidget);
      await tester.tap(starIcon);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Watchlist'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE24DECFUT'), findsOneWidget);

      await tester.tap(find.text('Futures'));
      await tester.pumpAndSettle();

      // 5. Tap the instrument (not the star) to open its detail screen.
      await tester.tap(find.text('RELIANCE24DECFUT'));
      await tester.pumpAndSettle();
      expect(find.text('Reliance Industries Futures — Dec Expiry'),
          findsOneWidget);
      expect(find.text('High'), findsOneWidget);
      expect(find.text('(TradingView integration — Phase 5)'), findsOneWidget);

      // 6. Tap BUY to open the order sheet.
      await tester.tap(find.widgetWithText(ElevatedButton, 'BUY'));
      await tester.pumpAndSettle();
      expect(find.text('Intraday (MIS)'), findsOneWidget);
      expect(find.text('Order Type'), findsOneWidget);

      // 7. Open the Order Type list: only Market and Limit are offered —
      // CO/BO/AMO are gone for good, and SL/SL-M/GTT stay hidden until the
      // backend's Phase 6b is live. Then pick Limit.
      await tester.tap(find.text('Market (Instant LTP)'));
      await tester.pumpAndSettle();
      expect(find.text('Limit (Specified Price)'), findsOneWidget);
      expect(find.text('SL (Stop-Limit)'), findsNothing);
      expect(find.text('SL-M (Stop-Market)'), findsNothing);
      expect(find.text('Cover Order (CO)'), findsNothing);
      expect(find.text('Bracket Order (BO / Robo)'), findsNothing);
      expect(find.textContaining('AMO'), findsNothing);
      expect(find.textContaining('GTT'), findsNothing);
      await tester.tap(find.text('Limit (Specified Price)').last);
      await tester.pumpAndSettle();
      expect(find.text('Limit Price (₹)'), findsOneWidget);

      // 8. Place the order and dismiss the summary dialog.
      final placeOrderFinder = find.text('PLACE BUY ORDER');
      await tester.ensureVisible(placeOrderFinder);
      await tester.tap(placeOrderFinder);
      await tester.pumpAndSettle();
      expect(find.text('BUY Order Placed (Demo)'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Pop the detail screen, back to the Futures sub-tab.
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      // 9. Options sub-tab.
      await tester.ensureVisible(find.text('Options'));
      await tester.tap(find.text('Options'));
      await tester.pumpAndSettle();
      expect(find.text('NIFTY24DEC24000CE'), findsOneWidget);
      expect(find.text('BANKNIFTY24DEC48000PE'), findsOneWidget);

      // 10. IPOs sub-tab — a separate Apply flow, not the shared Buy/Sell
      // order engine used by Futures/Options/Commodity (REQUIREMENTS.md §2a).
      await tester.ensureVisible(find.text('IPOs'));
      await tester.tap(find.text('IPOs'));
      await tester.pumpAndSettle();
      expect(find.text('Northgate Renewables Ltd.'),
          findsOneWidget); // status: open

      // Only the open IPO's "Apply" button is enabled — tap it.
      await tester.tap(find.widgetWithText(OutlinedButton, 'Apply'));
      await tester.pumpAndSettle();
      expect(find.text('Lots'), findsOneWidget);
      await tester
          .tap(find.widgetWithText(ElevatedButton, 'SUBMIT APPLICATION'));
      await tester.pumpAndSettle();
      expect(find.text('Application Submitted (Demo)'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      // Scroll to confirm the other mock IPOs (e.g. an "upcoming" one) are
      // also listed further down.
      await tester.dragUntilVisible(
        find.text('Sundari Textiles Ltd.'),
        find.byType(ListView),
        const Offset(0, -150),
      );
      expect(find.text('Sundari Textiles Ltd.'),
          findsOneWidget); // status: upcoming

      // 11. Commodity sub-tab.
      await tester.ensureVisible(find.text('Commodity'));
      await tester.tap(find.text('Commodity'));
      await tester.pumpAndSettle();
      expect(find.text('GOLD24DECFUT'), findsOneWidget);
      expect(find.text('CRUDEOIL24DECFUT'), findsOneWidget);

      // 12. The pinned Orders/Portfolio buttons open their placeholders —
      // whether "Orders" merges Order Book + Position Book is still an open
      // question (REQUIREMENTS.md §2b), so both are placeholders for now.
      await tester.tap(find.byTooltip('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Orders'), findsNWidgets(2));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Portfolio'));
      await tester.pumpAndSettle();
      expect(find.text('Portfolio'), findsNWidgets(2));
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    },
  );
}
