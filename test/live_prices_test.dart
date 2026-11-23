import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/live_price_model.dart';
import 'package:tfn/features/trading/providers/price_feed_provider.dart';
import 'package:tfn/features/trading/providers/price_store_provider.dart';
import 'package:tfn/features/trading/widgets/instrument_list_item.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_reverb.dart';

/// Tests for the live price feed (docs/paper-trading/PHASE_1 §4): how ticks
/// merge into the shared store, how they overlay an instrument, and how the
/// Equity list and the detail page react while the user watches.
void main() {
  final now = DateTime(2026, 11, 23, 12, 0);

  /// A `prices.updated` payload with the given `(id, ltp, ch, chp)` entries.
  Map<String, dynamic> tick(List<(int, String, String, String)> entries) => {
        'ts': '2026-11-23T07:09:19Z',
        'prices': [
          for (final (id, ltp, ch, chp) in entries)
            {'id': id, 'ltp': ltp, 'ch': ch, 'chp': chp, 'oi': 0},
        ],
      };

  group('the price store', () {
    test('merges ticks and keeps prices that were not mentioned', () {
      final store = PriceStoreNotifier();
      store.applyMessage(
        tick([
          (101, '100.50', '1.00', '1.01'),
          (102, '200.00', '-2.00', '-0.99')
        ]),
        now: now,
      );
      store.applyMessage(tick([(101, '101.00', '1.50', '1.51')]), now: now);

      expect(store.state[101]!.ltp, 101.00);
      expect(store.state[101]!.change, 1.50);
      expect(store.state[102]!.ltp, 200.00); // untouched by the second tick
    });

    test('skips malformed entries without losing the good ones', () {
      final store = PriceStoreNotifier();
      store.applyMessage({
        'prices': [
          {'id': 'x', 'ltp': '5'}, // bad id
          {'id': 1}, // no price
          {'id': 2, 'ltp': '0'}, // not a real price
          'oops',
          {'id': 3, 'ltp': '12.50', 'ch': null, 'chp': null},
        ],
      }, now: now);
      expect(store.state.keys, [3]);
      expect(store.state[3]!.change, isNull);
    });

    test('a message with no prices list changes nothing', () {
      final store = PriceStoreNotifier();
      store.applyMessage({'prices': 'nope'}, now: now);
      store.applyMessage({}, now: now);
      expect(store.state, isEmpty);
    });

    test('forget drops only the given ids; clear drops everything', () {
      final store = PriceStoreNotifier();
      store.applyMessage(
        tick([(1, '10.00', '0', '0'), (2, '20.00', '0', '0')]),
        now: now,
      );
      store.forget([1, null]);
      expect(store.state.keys, [2]);
      store.clear();
      expect(store.state, isEmpty);
    });

    test('two ticks with the same numbers are equal', () {
      expect(
        LivePrice(ltp: 1, change: 2, changePercent: 3, receivedAt: now),
        LivePrice(
          ltp: 1,
          change: 2,
          changePercent: 3,
          receivedAt: now.add(const Duration(seconds: 5)),
        ),
      );
    });
  });

  group('Instrument.withLive', () {
    test('lays the tick over the price and widens high and low', () {
      final base = testEquity(101, 'RELIANCE', price: 250); // high 255, low 245
      final up = base.withLive(
        LivePrice(ltp: 260, change: 9, changePercent: 3.6, receivedAt: now),
      );
      expect(up.price, 260);
      expect(up.changeAmount, 9);
      expect(up.high, 260); // a new price above the high IS the new high
      expect(up.low, 245);

      final down = base.withLive(LivePrice(ltp: 240, receivedAt: now));
      expect(down.low, 240);
      expect(down.high, 255);
      expect(down.changeAmount, base.changeAmount); // kept when not sent
    });

    test('a tick clears stale, and no tick leaves the instrument as is', () {
      final stale = testEquity(101, 'RELIANCE', isStale: true);
      expect(stale.withLive(null), same(stale));
      expect(
        stale.withLive(LivePrice(ltp: 250, receivedAt: now)).isStale,
        isFalse,
      );
    });
  });

  group('in the app', () {
    late FakeReverbSocketService socket;
    late FakeInstrumentsRepository instruments;

    Future<void> openEquity(
      WidgetTester tester, {
      FakeInstrumentsRepository? repo,
    }) async {
      socket = FakeReverbSocketService();
      instruments = repo ?? FakeInstrumentsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(socket: socket, instruments: instruments),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equity'));
      await tester.pumpAndSettle();
    }

    Future<void> push(
      WidgetTester tester,
      List<(int, String, String, String)> entries,
    ) async {
      socket.emit(priceChannel('equity'), pricesUpdatedEvent, tick(entries));
      // One pump delivers the pushed message to the store, the next rebuilds
      // the rows that watch it.
      await tester.pump();
      await tester.pump();
    }

    Finder row(String symbol) =>
        find.widgetWithText(InstrumentListItem, symbol);

    testWidgets('subscribes to the equity price channel on the Market tab',
        (WidgetTester tester) async {
      await openEquity(tester);
      expect(socket.subscriptions,
          contains('paper-trading.prices.equity|prices.updated'));
    });

    testWidgets('a tick moves that share\'s price in the list, and only it',
        (WidgetTester tester) async {
      await openEquity(tester);
      expect(
          find.descendant(of: row('RELIANCE'), matching: find.text('₹2874.30')),
          findsOneWidget);

      await push(tester, [(101, '2880.50', '18.40', '0.64')]);

      expect(
          find.descendant(of: row('RELIANCE'), matching: find.text('₹2880.50')),
          findsOneWidget);
      expect(
          find.descendant(
              of: row('RELIANCE'), matching: find.text('+18.40 (+0.64%)')),
          findsOneWidget);
      // TCS was not in the tick, so it keeps the price it loaded with.
      expect(find.descendant(of: row('TCS'), matching: find.text('₹4100.00')),
          findsOneWidget);
    });

    testWidgets('the detail page follows the live price while it is open',
        (WidgetTester tester) async {
      await openEquity(tester);
      await tester.tap(row('RELIANCE'));
      await tester.pumpAndSettle();
      expect(find.text('₹2874.30'), findsOneWidget);

      await push(tester, [(101, '2890.00', '27.90', '0.97')]);
      // Twice: the headline price, and the day's High, which a price above it
      // widens to the same number.
      expect(find.text('₹2890.00'), findsNWidgets(2));
      expect(find.text('+27.90 (+0.97%)'), findsOneWidget);
      expect(find.text('₹2874.30'), findsNothing);

      await push(tester, [(101, '2870.00', '7.90', '0.28')]);
      expect(find.text('₹2870.00'), findsOneWidget);
    });

    testWidgets('a share loaded with a stale price becomes tradable on a tick',
        (WidgetTester tester) async {
      await openEquity(
        tester,
        repo: FakeInstrumentsRepository(
          instruments: [testEquity(101, 'RELIANCE', isStale: true)],
        ),
      );
      await tester.tap(row('RELIANCE'));
      await tester.pumpAndSettle();

      // Stale: "—" instead of a price, and Buy is blocked with a reason.
      expect(find.text('Prices paused'), findsOneWidget);
      VoidCallback? buy() => tester
          .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'BUY'))
          .onPressed;
      expect(buy(), isNull);

      await push(tester, [(101, '250.00', '1.00', '0.40')]);
      await tester.pump();

      expect(find.text('Prices paused'), findsNothing);
      expect(buy(), isNotNull);
      expect(find.text('₹250.00'), findsOneWidget);
    });

    testWidgets('a malformed message is ignored without crashing',
        (WidgetTester tester) async {
      await openEquity(tester);
      socket.emit(
          priceChannel('equity'), pricesUpdatedEvent, {'prices': 'garbage'});
      await tester.pump();
      expect(tester.takeException(), isNull);
      expect(find.text('₹2874.30'), findsOneWidget);
    });

    testWidgets('a reconnect drops old ticks and reloads the list',
        (WidgetTester tester) async {
      await openEquity(tester);
      await push(tester, [(101, '2880.50', '18.40', '0.64')]);
      expect(find.text('₹2880.50'), findsOneWidget);
      final loads = instruments.queries.length;

      socket.setConnected(false);
      socket.setConnected(true); // came back: ticks may have been missed
      await tester.pumpAndSettle();

      expect(instruments.queries.length, greaterThan(loads));
      // Back to the freshly loaded REST price.
      expect(find.text('₹2874.30'), findsOneWidget);
      expect(find.text('₹2880.50'), findsNothing);
    });

    testWidgets('reloading the list lets the REST price win over an old tick',
        (WidgetTester tester) async {
      await openEquity(tester);
      await push(tester, [(101, '2880.50', '18.40', '0.64')]);

      // The server's REST price is now newer than that tick.
      instruments.instruments = [
        testEquity(101, 'RELIANCE', price: 2899.00),
        testEquity(102, 'TCS', price: 4100),
      ];
      final container =
          ProviderScope.containerOf(tester.element(find.byType(TfnApp)));
      container.invalidate(priceStoreProvider);
      await tester.pump();

      await tester.enterText(find.byType(TextField).first, 'REL');
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(find.text('₹2899.00'), findsOneWidget);
    });
  });
}
