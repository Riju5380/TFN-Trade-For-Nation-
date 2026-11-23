import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/models/segment_status_model.dart';
import 'package:tfn/features/trading/models/watchlist_item_model.dart';
import 'package:tfn/features/trading/providers/watchlist_provider.dart';
import 'package:tfn/features/trading/repository/watchlist_repository.dart';
import 'package:tfn/features/trading/widgets/instrument_list_item.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_watchlist.dart';

/// Tests for the real, server-backed watchlist
/// (docs/paper-trading/PHASE_1 §6.8): parsing, requests, the Watchlist tab's
/// states, and the star button's optimistic flip with rollback.
void main() {
  /// A watchlist response exactly as the docs show it.
  const apiJson = {
    'data': [
      {
        'id': 12,
        'instrument_id': 101,
        'added_at': '2026-11-04T04:31:10Z',
        'instrument': {
          'id': 101,
          'segment': 'equity',
          'exchange': 'NSE',
          'instrument_type': 'EQ',
          'symbol': 'RELIANCE',
          'name': 'Reliance Industries',
          'lot_size': 1,
          'tick_size': '0.05',
          'is_tradable': true,
          'price': {
            'ltp': '1315.80',
            'change': '4.10',
            'change_percent': '0.31',
            'high': '1318.00',
            'low': '1309.20',
            'prev_close': '1311.70',
            'is_stale': false,
          },
        },
      },
      {
        'id': 13,
        'instrument_id': 202,
        'added_at': '2026-11-04T04:35:00Z',
        // A segment the admin switched off: listed, but with no price.
        'instrument': {
          'id': 202,
          'segment': 'futures',
          'instrument_type': 'FUT',
          'symbol': 'NIFTY24DECFUT',
          'name': 'Nifty Futures',
          'price': null,
        },
      },
    ],
    'max_size': 50,
    'prices_status': 'live',
  };

  group('parsing and requests', () {
    test('parses the list, the limit and an item with no price', () {
      final result = WatchlistResult.fromJson(apiJson);
      expect(result.maxSize, 50);
      expect(result.items.length, 2);
      expect(result.items.first.instrument.symbol, 'RELIANCE');
      expect(result.items.first.instrument.price, 1315.80);
      expect(result.items.last.instrument.isStale, isTrue);
      expect(result.items.last.instrument.price, 0);
    });

    test('fetch, add and remove hit the right routes', () async {
      final seen = <http.Request>[];
      final repo = ApiWatchlistRepository(ApiClient(
        client: MockClient((request) async {
          seen.add(request);
          if (request.method == 'DELETE') return http.Response('', 204);
          if (request.method == 'POST') {
            return http.Response(
              jsonEncode({'data': (apiJson['data'] as List).first}),
              201,
            );
          }
          return http.Response(jsonEncode(apiJson), 200);
        }),
      ));

      final list = await repo.fetchWatchlist(token: 't');
      final added = await repo.add(token: 't', instrumentId: 101);
      await repo.remove(token: 't', instrumentId: 101); // 204, empty body

      expect(list.items.length, 2);
      expect(added.instrumentId, 101);
      expect(seen[0].url.path, endsWith('/paper-trading/watchlist'));
      expect(jsonDecode(seen[1].body), {'instrument_id': 101});
      expect(seen[2].method, 'DELETE');
      // Removal uses the INSTRUMENT id, not the row id.
      expect(seen[2].url.path, endsWith('/paper-trading/watchlist/101'));
    });
  });

  group('in the app', () {
    late FakeWatchlistRepository watchlist;

    Future<void> openMarket(
      WidgetTester tester, {
      FakeWatchlistRepository? repo,
      FakeSegmentsRepository? segments,
    }) async {
      watchlist = repo ?? FakeWatchlistRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(watchlist: watchlist, segments: segments),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
    }

    Finder starOf(String symbol, IconData icon) => find.descendant(
          of: find.widgetWithText(InstrumentListItem, symbol),
          matching: find.byIcon(icon),
        );

    Future<void> openEquity(WidgetTester tester) async {
      await tester.tap(find.text('Equity'));
      await tester.pumpAndSettle();
    }

    testWidgets('an empty watchlist says how to add a share',
        (WidgetTester tester) async {
      await openMarket(tester);
      expect(find.textContaining('Your watchlist is empty'), findsOneWidget);
    });

    testWidgets('the Watchlist tab lists what the server has',
        (WidgetTester tester) async {
      await openMarket(
        tester,
        repo: FakeWatchlistRepository(items: [
          testWatchlistItem(1, testEquity(101, 'RELIANCE', price: 2874.3)),
          testWatchlistItem(2, testEquity(102, 'TCS', price: 4100)),
        ]),
      );
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('TCS'), findsOneWidget);
      expect(find.text('₹2874.30'), findsOneWidget);
    });

    testWidgets('typing in the search bar narrows the list',
        (WidgetTester tester) async {
      await openMarket(
        tester,
        repo: FakeWatchlistRepository(items: [
          testWatchlistItem(1, testEquity(101, 'RELIANCE')),
          testWatchlistItem(2, testEquity(102, 'TCS')),
        ]),
      );
      await tester.enterText(find.byType(TextField), 'TCS');
      await tester.pumpAndSettle();
      expect(find.widgetWithText(InstrumentListItem, 'TCS'), findsOneWidget);
      expect(find.widgetWithText(InstrumentListItem, 'RELIANCE'), findsNothing);
    });

    testWidgets('an item of a switched-off segment shows Segment closed',
        (WidgetTester tester) async {
      final closed = Instrument.fromApi({
        'id': 202,
        'segment': 'futures',
        'symbol': 'NIFTY24DECFUT',
        'name': 'Nifty Futures',
        'price': null,
      });
      await openMarket(
        tester,
        repo: FakeWatchlistRepository(
          items: [testWatchlistItem(1, closed)],
        ),
        segments: FakeSegmentsRepository(
          // As the real server lists them: futures present but switched off.
          info: SegmentsInfo(segments: [
            testSegment('equity'),
            testSegment('futures', enabled: false, isOpen: false),
          ]),
        ),
      );
      expect(find.text('NIFTY24DECFUT'), findsOneWidget);
      expect(find.text('Segment closed'), findsOneWidget);
    });

    testWidgets('a failed load shows Retry, which recovers',
        (WidgetTester tester) async {
      final repo = FakeWatchlistRepository(items: [
        testWatchlistItem(1, testEquity(101, 'RELIANCE')),
      ])
        ..fetchError =
            const ApiException(statusCode: 500, message: 'Server error');
      await openMarket(tester, repo: repo);
      expect(find.text('Server error'), findsOneWidget);

      repo.fetchError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);
    });

    testWidgets('starring a share adds it to the server and the Watchlist tab',
        (WidgetTester tester) async {
      await openMarket(tester);
      await openEquity(tester);

      await tester.tap(starOf('RELIANCE', Icons.star_border_rounded));
      await tester.pumpAndSettle();

      expect(watchlist.adds, [101]);
      expect(starOf('RELIANCE', Icons.star_rounded), findsOneWidget);

      await tester.tap(find.text('Watchlist'));
      await tester.pumpAndSettle();
      expect(
          find.widgetWithText(InstrumentListItem, 'RELIANCE'), findsOneWidget);
    });

    testWidgets('the star flips at once, before the server answers',
        (WidgetTester tester) async {
      final repo = FakeWatchlistRepository()..addGate = Completer<void>();
      await openMarket(tester, repo: repo);
      await openEquity(tester);

      await tester.tap(starOf('RELIANCE', Icons.star_border_rounded));
      await tester.pump(); // the server has NOT answered yet
      expect(starOf('RELIANCE', Icons.star_rounded), findsOneWidget);

      repo.addGate!.complete();
      await tester.pumpAndSettle();
      expect(starOf('RELIANCE', Icons.star_rounded), findsOneWidget);
    });

    testWidgets('a full watchlist flips the star back and says so',
        (WidgetTester tester) async {
      final repo = FakeWatchlistRepository()
        ..addError = const ApiException(
          statusCode: 422,
          message: 'Your watchlist is full (50 instruments).',
          body: {'reason': 'watchlist_full'},
        );
      await openMarket(tester, repo: repo);
      await openEquity(tester);

      await tester.tap(starOf('RELIANCE', Icons.star_border_rounded));
      await tester.pumpAndSettle();

      expect(starOf('RELIANCE', Icons.star_border_rounded), findsOneWidget);
      expect(find.text('Your watchlist is full (50 instruments).'),
          findsOneWidget);
    });

    testWidgets('unstarring removes it by instrument id',
        (WidgetTester tester) async {
      await openMarket(
        tester,
        repo: FakeWatchlistRepository(items: [
          testWatchlistItem(7, testEquity(101, 'RELIANCE')),
        ]),
      );
      await openEquity(tester);
      expect(starOf('RELIANCE', Icons.star_rounded), findsOneWidget);

      await tester.tap(starOf('RELIANCE', Icons.star_rounded));
      await tester.pumpAndSettle();

      expect(watchlist.removes, [101]);
      expect(starOf('RELIANCE', Icons.star_border_rounded), findsOneWidget);
    });

    testWidgets('a failed removal puts the star back',
        (WidgetTester tester) async {
      final repo = FakeWatchlistRepository(items: [
        testWatchlistItem(7, testEquity(101, 'RELIANCE')),
      ])
        ..removeError = Exception('offline');
      await openMarket(tester, repo: repo);
      await openEquity(tester);

      await tester.tap(starOf('RELIANCE', Icons.star_rounded));
      await tester.pumpAndSettle();

      expect(starOf('RELIANCE', Icons.star_rounded), findsOneWidget);
      expect(find.textContaining('Could not update your watchlist'),
          findsOneWidget);
    });

    testWidgets('a double tap on the same star sends only one request',
        (WidgetTester tester) async {
      final repo = FakeWatchlistRepository();
      await openMarket(tester, repo: repo);
      final container =
          ProviderScope.containerOf(tester.element(find.byType(TfnApp)));
      final notifier = container.read(watchlistProvider.notifier);
      final share = testEquity(101, 'RELIANCE');

      await Future.wait([notifier.toggle(share), notifier.toggle(share)]);
      await tester.pumpAndSettle();

      expect(repo.adds.length, 1);
      expect(repo.removes, isEmpty);
    });
  });
}
