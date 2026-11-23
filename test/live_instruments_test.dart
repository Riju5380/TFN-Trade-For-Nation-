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
import 'package:tfn/features/trading/repository/instruments_repository.dart';
import 'package:tfn/features/trading/utils/money_format.dart';
import 'package:tfn/features/trading/widgets/instrument_list_item.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for the live (server-backed) Equity list: parsing the API's
/// instrument rows, the request it makes, the screen's states, and the typing
/// debounce that protects the 60-per-minute rate limit.
void main() {
  /// A row exactly as the live server returned it on 23 Nov 2026.
  const liveRow = {
    'id': 2646,
    'segment': 'equity',
    'exchange': 'NSE',
    'instrument_type': 'EQ',
    'symbol': 'ADANIENT',
    'name': 'ADANI ENTERPRISES LIMITED',
    'lot_size': 1,
    'tick_size': '10.00',
    'is_tradable': true,
    'price': {
      'ltp': '2719.10',
      'change': '10.10',
      'change_percent': '0.37',
      'open': '2746.00',
      'high': '2777.00',
      'low': '2706.00',
      'prev_close': '2709.00',
      'is_stale': false,
    },
  };

  group('Instrument.fromApi', () {
    test('parses a live equity row', () {
      final i = Instrument.fromApi(liveRow);
      expect(i.id, 2646);
      expect(i.symbol, 'ADANIENT');
      expect(i.price, 2719.10);
      expect(i.changePercent, 0.37);
      expect(i.segment, MarketSegment.equity);
      expect(i.tickSize, '10.00');
      expect(i.isStale, isFalse);
      expect(i.isTradable, isTrue);
      expect(i.isIndex, isFalse);
    });

    test('a row with no price block is stale, not a fake zero price', () {
      final i = Instrument.fromApi({...liveRow, 'price': null});
      expect(i.isStale, isTrue);
      expect(i.price, 0);
    });

    test('a stale tick and an index are flagged', () {
      final stale = Instrument.fromApi({
        ...liveRow,
        'price': {...(liveRow['price'] as Map), 'is_stale': true},
      });
      expect(stale.isStale, isTrue);
      expect(
          Instrument.fromApi({...liveRow, 'instrument_type': 'INDEX'}).isIndex,
          isTrue);
    });
  });

  test('money format keeps paise and groups the Indian way', () {
    expect(formatMoney(2719.1), '₹2,719.10');
    expect(formatMoney(1000000), '₹10,00,000.00');
    expect(formatMoney(null), '—');
    expect(formatMoney(100.5, signed: true), '+₹100.50');
    expect(formatMoney(-57), '-₹57.00');
    expect(formatMoney(0, signed: true), '₹0.00');
  });

  test('the repository asks for the segment, search text and page size',
      () async {
    late http.Request seen;
    final repo = ApiInstrumentsRepository(ApiClient(
      client: MockClient((request) async {
        seen = request;
        return http.Response(
          jsonEncode({
            'data': [liveRow],
            'links': {},
            'meta': {'current_page': 1, 'last_page': 1},
          }),
          200,
        );
      }),
    ));

    final page = await repo.fetchInstruments(
        token: 't', segment: 'equity', query: ' rel ');
    expect(seen.url.path, endsWith('/paper-trading/instruments'));
    expect(seen.url.queryParameters['segment'], 'equity');
    expect(seen.url.queryParameters['q'], 'rel');
    expect(seen.url.queryParameters['per_page'], '100');
    expect(page.items.single.symbol, 'ADANIENT');
  });

  group('Equity tab', () {
    Future<FakeInstrumentsRepository> openEquity(
      WidgetTester tester, {
      FakeInstrumentsRepository? instruments,
    }) async {
      final fake = instruments ?? FakeInstrumentsRepository();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(instruments: fake),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equity'));
      await tester.pumpAndSettle();
      return fake;
    }

    testWidgets('lists the server instruments', (WidgetTester tester) async {
      await openEquity(tester);
      expect(find.text('RELIANCE'), findsOneWidget);
      expect(find.text('₹2874.30'), findsOneWidget);
    });

    testWidgets(
        'scrolling to the end loads the next page, and the last share '
        'can be scrolled clear of the floating nav bar',
        (WidgetTester tester) async {
      // 30 shares, 10 per page: the first request must not be the only one.
      final fake = FakeInstrumentsRepository(
        instruments: [
          for (var i = 1; i <= 30; i++)
            testEquity(i, 'SH${i.toString().padLeft(2, '0')}'),
        ],
      )..pageSize = 10;
      await openEquity(tester, instruments: fake);
      expect(fake.pagesAsked, [1]);
      expect(find.text('SH30'), findsNothing);

      final list = find.byType(Scrollable).last;
      // Keep scrolling down until the last page has been requested.
      for (var i = 0; i < 12; i++) {
        await tester.drag(list, const Offset(0, -600));
        await tester.pumpAndSettle();
      }
      expect(fake.pagesAsked, containsAll([1, 2, 3]));

      // The last share is on screen and ABOVE the floating bar.
      final last = find.text('SH30');
      expect(last, findsOneWidget);
      final navTop = tester.getTopLeft(find.byType(BottomNavBar)).dy;
      expect(tester.getBottomLeft(last).dy, lessThan(navTop));
    });

    testWidgets('a share with no live price shows a dash',
        (WidgetTester tester) async {
      await openEquity(
        tester,
        instruments: FakeInstrumentsRepository(
          instruments: [testEquity(5, 'NOPRICE', isStale: true)],
        ),
      );
      expect(find.text('NOPRICE'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    });

    testWidgets('a failed load shows Retry, which recovers',
        (WidgetTester tester) async {
      final fake = FakeInstrumentsRepository()
        ..error = const ApiException(statusCode: 500, message: 'Server error');
      await openEquity(tester, instruments: fake);
      expect(find.text('Server error'), findsOneWidget);

      fake.error = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.text('RELIANCE'), findsOneWidget);
    });

    testWidgets('segment_disabled shows a calm note with no Retry',
        (WidgetTester tester) async {
      final fake = FakeInstrumentsRepository()
        ..error = const ApiException(
          statusCode: 403,
          message: 'x',
          body: {'reason': 'segment_disabled'},
        );
      await openEquity(tester, instruments: fake);
      expect(find.text('Equity is not available right now.'), findsOneWidget);
      expect(find.text('Retry'), findsNothing);
    });

    testWidgets('typing searches the server once, after the pause',
        (WidgetTester tester) async {
      final fake = await openEquity(tester);
      final before = fake.queries.length;

      await tester.enterText(find.byType(TextField).first, 'T');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField).first, 'TC');
      await tester.pump(const Duration(milliseconds: 100));
      await tester.enterText(find.byType(TextField).first, 'TCS');
      // Still inside the typing pause: no new request yet.
      await tester.pump(const Duration(milliseconds: 200));
      expect(fake.queries.length, before);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();
      expect(fake.queries.length, before + 1, reason: '${fake.queries}');
      expect(fake.queries.last, 'TCS');
      expect(find.widgetWithText(InstrumentListItem, 'TCS'), findsOneWidget);
      expect(find.widgetWithText(InstrumentListItem, 'RELIANCE'), findsNothing);
    });
  });
}
