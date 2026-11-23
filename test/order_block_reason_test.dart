import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/models/segment_status_model.dart';
import 'package:tfn/features/trading/screens/market/instrument_detail_screen.dart';
import 'package:tfn/features/trading/utils/order_block_reason.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for the rule that decides whether Buy/Sell are enabled
/// (docs/paper-trading/PHASE_2 §6.2) and for the detail screen that applies it.
void main() {
  const mockFuture = Instrument(
    symbol: 'TESTFUT',
    name: 'Test Future',
    price: 100,
    changeAmount: 1,
    changePercent: 1,
    high: 101,
    low: 99,
    prevClose: 99,
    segment: MarketSegment.futures,
  );

  SegmentsInfo equity({
    bool enabled = true,
    bool isOpen = true,
    String pricesStatus = 'live',
    String? closedReason,
  }) {
    return SegmentsInfo(
      segments: [
        SegmentStatus(
          key: 'equity',
          label: 'Equity',
          enabled: enabled,
          isOpen: isOpen,
          openTime: '09:15',
          closedReason: closedReason,
        ),
      ],
      pricesStatus: pricesStatus,
    );
  }

  group('orderBlockReason', () {
    test('a tradable share in an open, live equity segment is allowed', () {
      expect(orderBlockReason(testEquity(1, 'AAA'), equity()), isNull);
    });

    test('mock data without a server id says trading opens soon', () {
      expect(orderBlockReason(mockFuture, equity()), 'Trading opens soon');
    });

    test('an index is never tradable', () {
      const index = Instrument(
        id: 9,
        symbol: 'NIFTY 50',
        name: 'Nifty',
        price: 1,
        changeAmount: 0,
        changePercent: 0,
        high: 1,
        low: 1,
        prevClose: 1,
        segment: MarketSegment.equity,
        isIndex: true,
      );
      expect(orderBlockReason(index, equity()), 'Indices cannot be traded');
    });

    test('is_tradable false is blocked', () {
      expect(
        orderBlockReason(testEquity(1, 'AAA', isTradable: false), equity()),
        'This instrument cannot be traded',
      );
    });

    test('segments not loaded yet blocks with a checking note', () {
      expect(orderBlockReason(testEquity(1, 'AAA'), null),
          'Checking market status…');
    });

    test('a disabled segment is blocked', () {
      expect(orderBlockReason(testEquity(1, 'AAA'), equity(enabled: false)),
          'Trading opens soon');
    });

    test('closed market uses the server reason and opening time', () {
      expect(
        orderBlockReason(testEquity(1, 'AAA'),
            equity(isOpen: false, closedReason: 'outside_hours')),
        'Market closed — opens 09:15',
      );
      expect(
        orderBlockReason(testEquity(1, 'AAA'),
            equity(isOpen: false, closedReason: 'weekend')),
        'Market closed for the weekend',
      );
    });

    test('paused prices or a stale price show Prices paused', () {
      expect(
          orderBlockReason(
              testEquity(1, 'AAA'), equity(pricesStatus: 'paused')),
          'Prices paused');
      expect(orderBlockReason(testEquity(1, 'AAA', isStale: true), equity()),
          'Prices paused');
    });
  });

  group('instrument detail screen', () {
    Future<void> pumpDetail(
      WidgetTester tester,
      Instrument instrument,
      FakeSegmentsRepository segments,
    ) async {
      // The login token only exists after the session is restored (the real
      // app does this at start-up); the segments fetch needs it.
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(segments: segments),
      ]);
      addTearDown(container.dispose);
      await container.read(authProvider.notifier).restoreSession();

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child:
              MaterialApp(home: InstrumentDetailScreen(instrument: instrument)),
        ),
      );
      await tester.pumpAndSettle();
    }

    VoidCallback? onPressedOf(WidgetTester tester, String label) => tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, label))
        .onPressed;

    testWidgets('open equity: Buy and Sell are enabled, no note',
        (WidgetTester tester) async {
      await pumpDetail(
          tester, testEquity(101, 'RELIANCE'), FakeSegmentsRepository());
      expect(onPressedOf(tester, 'BUY'), isNotNull);
      expect(onPressedOf(tester, 'SELL'), isNotNull);
      expect(find.text('Trading opens soon'), findsNothing);
    });

    testWidgets('closed equity: disabled with the closed reason',
        (WidgetTester tester) async {
      await pumpDetail(
        tester,
        testEquity(101, 'RELIANCE'),
        FakeSegmentsRepository(
          info: SegmentsInfo(segments: [
            testSegment('equity', isOpen: false),
          ]),
        ),
      );
      expect(onPressedOf(tester, 'BUY'), isNull);
      expect(find.textContaining('Market'), findsWidgets);
    });

    testWidgets('mock futures: disabled with Trading opens soon',
        (WidgetTester tester) async {
      await pumpDetail(tester, mockFuture, FakeSegmentsRepository());
      expect(find.text('Trading opens soon'), findsOneWidget);
      expect(onPressedOf(tester, 'BUY'), isNull);
    });
  });
}
