import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/segment_status_model.dart';
import 'package:tfn/features/trading/providers/market_tab_provider.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests that the Market sub-tabs follow the server's `GET /segments`:
/// Watchlist always, a tab per enabled segment, "Closed" tags, a paused-prices
/// banner, and the new Equity tab.
void main() {
  test('SegmentsInfo parses the documented /segments answer', () {
    final info = SegmentsInfo.fromJson({
      'segments': [
        {
          'key': 'equity',
          'label': 'Equity',
          'enabled': true,
          'is_open': true,
          'open_time': '09:15',
          'close_time': '15:30',
          'timezone': 'Asia/Kolkata',
          'next_open_at': null,
          'closed_reason': null,
        },
        {
          'key': 'commodity',
          'label': 'Commodity',
          'enabled': true,
          'is_open': false,
          'open_time': '09:00',
          'close_time': '23:30',
          'next_open_at': '2026-11-09T03:30:00Z',
          'closed_reason': 'weekend',
        },
        {
          'key': 'futures',
          'label': 'Futures',
          'enabled': false,
          'is_open': false,
          'closed_reason': 'disabled',
        },
      ],
      'prices_status': 'paused',
    });
    expect(info.pricesPaused, isTrue);
    expect(info.byKey('equity')!.enabled, isTrue);
    expect(info.byKey('commodity')!.isOpen, isFalse);
    expect(info.byKey('commodity')!.nextOpenAt, isNotNull);
    expect(info.byKey('futures')!.enabled, isFalse);
    expect(info.byKey('nope'), isNull);
  });

  /// Pumps the app on the Market tab with the given segments fake.
  Future<void> openMarket(
    WidgetTester tester,
    FakeSegmentsRepository segments,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          ...loggedInAuthOverrides(),
          ...liveCallsOverrides(),
          ...communityChatOverrides(),
          ...paperWalletOverrides(segments: segments),
        ],
        child: const TfnApp(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
    await tester.pumpAndSettle();
  }

  testWidgets('all segments enabled: every tab is shown, Equity lists shares',
      (WidgetTester tester) async {
    await openMarket(tester, FakeSegmentsRepository());
    for (final label in [
      'Watchlist',
      'Equity',
      'Futures',
      'Options',
      'Commodity',
      'IPOs',
    ]) {
      expect(find.text(label), findsOneWidget, reason: '$label tab');
    }

    await tester.tap(find.text('Equity'));
    await tester.pumpAndSettle();
    expect(find.text('RELIANCE'), findsOneWidget);
    expect(find.text('TCS'), findsOneWidget);
  });

  testWidgets('nothing enabled: only Watchlist is shown',
      (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository(
        info: SegmentsInfo(segments: [
          testSegment('equity', enabled: false, isOpen: false),
          testSegment('futures', enabled: false, isOpen: false),
          testSegment('options', enabled: false, isOpen: false),
          testSegment('commodity', enabled: false, isOpen: false),
        ]),
      ),
    );
    expect(find.text('Watchlist'), findsOneWidget);
    for (final label in ['Equity', 'Futures', 'Options', 'Commodity', 'IPOs']) {
      expect(find.text(label), findsNothing, reason: '$label must be hidden');
    }
  });

  testWidgets('IPOs tab only appears when the server lists an enabled ipo row',
      (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository(
        info: SegmentsInfo(segments: [
          testSegment('equity'),
          testSegment('futures'),
          testSegment('options'),
          testSegment('commodity'),
          // no `ipo` row at all
        ]),
      ),
    );
    expect(find.text('Equity'), findsOneWidget);
    expect(find.text('IPOs'), findsNothing);
  });

  testWidgets('segments request fails: Watchlist only, no crash',
      (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository()
        ..error = const ApiException(statusCode: 500, message: 'down'),
    );
    expect(find.text('Watchlist'), findsOneWidget);
    expect(find.text('Equity'), findsNothing);
  });

  testWidgets('a closed segment gets a Closed tag; open ones do not',
      (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository(
        info: SegmentsInfo(segments: [
          testSegment('equity'),
          testSegment('commodity', isOpen: false),
        ]),
      ),
    );
    expect(find.text('Closed'), findsOneWidget);
  });

  testWidgets('paused prices show a banner', (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository(
        info: SegmentsInfo(
          segments: [testSegment('equity')],
          pricesStatus: 'paused',
        ),
      ),
    );
    expect(find.textContaining('Prices paused'), findsOneWidget);
  });

  testWidgets('a jump request to a hidden tab is ignored and cleared',
      (WidgetTester tester) async {
    await openMarket(
      tester,
      FakeSegmentsRepository(
        info: SegmentsInfo(segments: [testSegment('equity')]),
      ),
    );
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TabBar)),
    );
    container.read(marketTabRequestProvider.notifier).state =
        MarketTabKey.ipo; // not shown
    await tester.pumpAndSettle();
    expect(container.read(marketTabRequestProvider), isNull);
    expect(find.text('IPOs'), findsNothing);
  });
}
