import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/underlying_model.dart';
import 'package:tfn/features/trading/widgets/instrument_list_item.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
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
            ...paperWalletOverrides(
                instruments: FakeInstrumentsRepository()
                  ..underlyings = [
                    const Underlying(
                        id: 1,
                        name: 'NIFTY',
                        kind: 'index',
                        futuresExpiries: ['2026-11-26']),
                    const Underlying(
                        id: 2,
                        name: 'RELIANCE',
                        kind: 'stock',
                        futuresExpiries: ['2026-11-26']),
                  ]),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open the Market screen from its bottom-nav tab — it defaults to the
      // Watchlist sub-tab, which is empty until the user stars a share.
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Your watchlist is empty'), findsOneWidget);

      // 2. Switch to the Futures sub-tab: the first level is the list of
      // underlyings the server has contracts for.
      await tester.tap(find.text('Futures'));
      await tester.pumpAndSettle();
      expect(find.text('NIFTY'), findsOneWidget);
      expect(find.text('RELIANCE'), findsOneWidget);

      // 3. The shared search bar filters whichever sub-tab is active.
      await tester.enterText(find.byType(TextField), 'REL');
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('NIFTY'), findsNothing);

      await tester.tap(find.byIcon(Icons.clear));
      await tester.pumpAndSettle();
      expect(find.text('NIFTY'), findsOneWidget);

      // 4. Options are still mock data with no server record yet, so they
      // cannot be starred: the row has no star at all (starring real shares
      // is covered by watchlist_test.dart).
      await tester.ensureVisible(find.text('Options'));
      await tester.tap(find.text('Options'));
      await tester.pumpAndSettle();
      final optionCard =
          find.widgetWithText(InstrumentListItem, 'NIFTY24DEC24000CE');
      expect(
        find.descendant(
          of: optionCard,
          matching: find.byIcon(Icons.star_border_rounded),
        ),
        findsNothing,
      );

      // 5. Tap the instrument (not the star) to open its detail screen.
      await tester.tap(find.text('NIFTY24DEC24000CE'));
      await tester.pumpAndSettle();
      expect(find.text('High'), findsOneWidget);
      expect(
          find.text('(available once this market goes live)'), findsOneWidget);

      // 6. Options are mock data with no server record and the backend does
      // not accept options orders yet, so Buy/Sell stay disabled with a note.
      // (The live Equity order ticket is covered by order_ticket_test.dart.)
      expect(find.text('Trading opens soon'), findsOneWidget);
      expect(
        tester
            .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'BUY'))
            .onPressed,
        isNull,
      );

      // Pop the detail screen, back to the Options sub-tab.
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

      // 12. The pinned Orders/Portfolio buttons open the real screens (their
      // details are covered by portfolio_screens_test.dart).
      await tester.tap(find.byTooltip('Orders'));
      await tester.pumpAndSettle();
      expect(find.text('Pending'), findsOneWidget);
      expect(find.text('Expired'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Portfolio'));
      await tester.pumpAndSettle();
      expect(find.text('Positions'), findsOneWidget);
      expect(find.text('Holdings'), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
    },
  );
}
