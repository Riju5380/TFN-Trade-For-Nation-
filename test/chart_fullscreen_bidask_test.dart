import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tfn/app.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/shell/widgets/bottom_nav_bar.dart';
import 'package:tfn/features/trading/models/candle_model.dart';
import 'package:tfn/features/trading/models/indicator_settings_model.dart';
import 'package:tfn/features/trading/providers/chart_indicators_provider.dart';
import 'package:tfn/features/trading/providers/chart_provider.dart';
import 'package:tfn/features/trading/repository/chart_repository.dart';
import 'package:tfn/features/trading/screens/market/instrument_chart_screen.dart';
import 'package:tfn/features/trading/screens/market/instrument_detail_screen.dart';
import 'package:tfn/features/trading/widgets/instrument_chart.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_chart.dart';
import 'helpers/fake_community_chat.dart';
import 'helpers/fake_live_calls.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for the bid/ask row (parsing, display, the periodic refresh) and for
/// the full-screen chart page (opened from the detail page's expand button).
void main() {
  group('instrument detail parsing', () {
    test('reads bid, ask, spread, freeze limit and chart settings', () {
      final detail = InstrumentDetail.fromJson({
        'bid': '2687.70',
        'ask': '2687.90',
        'freeze_quantity': 100000,
        'isin': 'INE423A01024',
        'chart': {
          'intervals': ['5minute', 'day'],
          'session': '0915-1530',
        },
      });
      expect(detail.bid, 2687.70);
      expect(detail.ask, 2687.90);
      expect(detail.spread, closeTo(0.20, 1e-9));
      expect(detail.freezeQuantity, 100000);
      expect(detail.isin, 'INE423A01024');
      expect(detail.chart.intervals, ['5minute', 'day']);
    });

    test('an index has no bid or ask, so no spread', () {
      final detail = InstrumentDetail.fromJson({'bid': null, 'ask': null});
      expect(detail.bid, isNull);
      expect(detail.spread, isNull);
      expect(detail.chart.intervals, ChartConfig.standard.intervals);
    });

    test('the repository reads the wrapped data object', () async {
      late http.Request seen;
      final repo = ApiChartRepository(ApiClient(
        client: MockClient((request) async {
          seen = request;
          return http.Response(
            jsonEncode({
              'data': {
                'bid': '10.00',
                'ask': '10.10',
                'chart': {
                  'intervals': ['5minute'],
                },
              },
            }),
            200,
          );
        }),
      ));
      final detail =
          await repo.fetchInstrumentDetail(token: 't', instrumentId: 2646);
      expect(seen.url.path, endsWith('/paper-trading/instruments/2646'));
      expect(detail.ask, 10.10);
      expect(detail.chart.intervals, ['5minute']);
    });
  });

  group('bid and ask on the detail page', () {
    late FakeChartRepository chart;

    Future<void> openDetail(
      WidgetTester tester, {
      FakeChartRepository? repo,
    }) async {
      chart = repo ?? FakeChartRepository();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(chart: chart),
      ]);
      addTearDown(container.dispose);
      await tester.binding.setSurfaceSize(const Size(800, 2200));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await container.read(authProvider.notifier).restoreSession();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: InstrumentDetailScreen(
              instrument: testEquity(101, 'RELIANCE', price: 130),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the best bid, ask and the spread',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(find.text('Bid'), findsOneWidget);
      expect(find.text('Ask'), findsOneWidget);
      expect(find.text('Spread'), findsOneWidget);
      expect(find.text('₹129.90'), findsOneWidget);
      expect(find.text('₹130.10'), findsOneWidget);
      expect(find.text('₹0.20'), findsOneWidget);
    });

    testWidgets('is re-read every few seconds and updates in place',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(chart.detailCalls, 1);
      expect(find.text('₹129.90'), findsOneWidget);

      // The market moves; ten seconds later the page asks again.
      chart.bid = 130.20;
      chart.ask = 130.40;
      await tester.pump(instrumentDetailRefresh + const Duration(seconds: 1));
      await tester.pump();

      expect(chart.detailCalls, greaterThanOrEqualTo(2));
      expect(find.text('₹130.20'), findsOneWidget);
      expect(find.text('₹130.40'), findsOneWidget);
      expect(find.text('₹129.90'), findsNothing);
    });

    testWidgets('is hidden for an instrument with no order book',
        (WidgetTester tester) async {
      await openDetail(
        tester,
        repo: FakeChartRepository(bid: null, ask: null),
      );
      expect(find.text('Bid'), findsNothing);
      expect(find.text('Spread'), findsNothing);
    });

    testWidgets('the chart still works when the detail cannot be loaded',
        (WidgetTester tester) async {
      final repo = FakeChartRepository()..detailError = Exception('offline');
      await openDetail(tester, repo: repo);
      // No bid/ask, but the chart (with the standard intervals) is there.
      expect(find.text('Bid'), findsNothing);
      expect(find.byType(InstrumentChart), findsOneWidget);
      expect(find.text('5m'), findsOneWidget);
    });
  });

  group('the full-screen chart', () {
    late FakeChartRepository chart;

    /// Opens the whole app on a share's detail page.
    Future<void> openDetailInApp(WidgetTester tester) async {
      chart = FakeChartRepository();
      // The VIEW size (what MediaQuery reports): a tall, portrait screen.
      tester.view.physicalSize = const Size(800, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            ...loggedInAuthOverrides(),
            ...liveCallsOverrides(),
            ...communityChatOverrides(),
            ...paperWalletOverrides(chart: chart),
          ],
          child: const TfnApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(TfnNavItem, 'Market'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Equity'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(InkWell, 'RELIANCE').first);
      await tester.pumpAndSettle();
    }

    testWidgets('the expand button opens it on the same interval',
        (WidgetTester tester) async {
      await openDetailInApp(tester);
      await tester.tap(find.text('15m'));
      await tester.pumpAndSettle();
      expect(chart.intervalsAsked.last, '15minute');

      await tester.tap(find.byTooltip('Full screen chart'));
      await tester.pumpAndSettle();

      expect(find.byType(InstrumentChartScreen), findsOneWidget);
      // The full-screen chart opened on 15 minutes, not the 5-minute default.
      expect(chart.intervalsAsked.last, '15minute');
      final chip = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip));
      final selected = chip.where((c) => c.selected).single.label as Text;
      expect(selected.data, '15m');
      // The expand button is hidden on the full-screen page itself.
      expect(find.byTooltip('Full screen chart'), findsNothing);
      // The rotate button is there.
      expect(find.byTooltip('Landscape'), findsOneWidget);
    });

    testWidgets('it shows the share, the live price and the chart',
        (WidgetTester tester) async {
      await openDetailInApp(tester);
      await tester.tap(find.byTooltip('Full screen chart'));
      await tester.pumpAndSettle();

      final appBar = find.descendant(
        of: find.byType(AppBar),
        matching: find.text('RELIANCE'),
      );
      expect(appBar, findsOneWidget);
      expect(find.byType(InstrumentChart), findsOneWidget);
      expect(find.textContaining('hold to inspect'), findsOneWidget);
    });

    testWidgets('indicators chosen on the detail page carry over',
        (WidgetTester tester) async {
      await openDetailInApp(tester);
      await tester.tap(find.text('Indicators'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SMA 20'));
      await tester.pump();
      // Close the sheet by tapping the dimmed area above it.
      await tester.tapAt(const Offset(400, 40));
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Full screen chart'));
      await tester.pumpAndSettle();

      // The same setting is on in the full-screen chart.
      expect(find.text('Indicators (1)'), findsOneWidget);
    });

    testWidgets('on a short, wide screen (landscape) the chart stays usable',
        (WidgetTester tester) async {
      // A phone on its side: ~800 x 360 logical pixels, with both indicator
      // panels on. This used to squash the price area to a sliver.
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(chart: FakeChartRepository()),
      ]);
      addTearDown(container.dispose);
      // The VIEW size (what MediaQuery reports), not just the layout area.
      tester.view.physicalSize = const Size(800, 360);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await container.read(authProvider.notifier).restoreSession();
      container.read(chartIndicatorsProvider.notifier).state =
          const IndicatorSettings(rsi: true, macd: true, sma: true);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: InstrumentChartScreen(
              args: ChartScreenArgs(
                instrument: testEquity(101, 'RELIANCE', price: 130),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // No overflow errors, and the compact one-line readout is used.
      expect(tester.takeException(), isNull);
      expect(find.textContaining('hold to inspect'), findsNothing);
      expect(find.textContaining('SMA 20'), findsWidgets);
      // The panels did not fit, so the chart says so instead of silently
      // showing "Indicators (3)" with nothing drawn.
      expect(find.textContaining('RSI / MACD hidden'), findsOneWidget);
      // The chart keeps a usable height (the controls took one row, not three).
      final chartHeight =
          tester.getSize(find.byKey(const ValueKey('candle-chart'))).height;
      expect(chartHeight, greaterThan(200));
    });

    testWidgets('a back press returns to the detail page',
        (WidgetTester tester) async {
      await openDetailInApp(tester);
      await tester.tap(find.byTooltip('Full screen chart'));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.byType(InstrumentChartScreen), findsNothing);
      expect(find.byType(InstrumentDetailScreen), findsOneWidget);
    });
  });
}
