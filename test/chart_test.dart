import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tfn/core/network/api_client.dart';
import 'package:tfn/core/network/api_exception.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/trading/models/candle_model.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/repository/chart_repository.dart';
import 'package:tfn/features/trading/screens/market/instrument_detail_screen.dart';
import 'package:tfn/features/trading/utils/chart_series.dart';
import 'package:tfn/features/trading/widgets/instrument_chart.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_chart.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';
import 'helpers/fake_reverb.dart';

/// Tests for the chart and Day's Targets on the instrument detail page
/// (docs/paper-trading/PHASE_1 §6.7): the pure chart maths, the parsing and
/// requests, and the widgets (intervals, readout, scrolling, live price).
void main() {
  Candle candle(DateTime time, double close, {double volume = 100}) => Candle(
        time: time,
        open: close - 1,
        high: close + 2,
        low: close - 2,
        close: close,
        volume: volume,
      );

  group('chart maths', () {
    test('interval seconds, labels and intraday flag', () {
      expect(intervalSeconds('5minute'), 300);
      expect(intervalSeconds('15minute'), 900);
      expect(intervalSeconds('day'), 86400);
      expect(intervalSeconds('weird'), 0);
      expect(intervalLabel('5minute'), '5m');
      expect(intervalLabel('day'), '1D');
      expect(intervalLabel('weird'), 'weird');
      expect(isIntraday('15minute'), isTrue);
      expect(isIntraday('day'), isFalse);
    });

    test('the request window ends today and stays inside the server limits',
        () {
      // Found live: a `to` in the future makes the server drop today.
      final now = DateTime(2026, 11, 23, 13, 5);
      final five = candleWindow('5minute', now);
      expect(five.to, DateTime(2026, 11, 23));
      expect(five.from.isBefore(five.to), isTrue);
      expect(five.to.difference(five.from).inDays, lessThanOrEqualTo(90));
      final day = candleWindow('day', now);
      expect(day.to.difference(day.from).inDays, 365);
      expect(day.to.difference(day.from).inDays, lessThanOrEqualTo(3650));
    });

    test('visibleSlice cuts the window and clamps the scroll offset', () {
      final start = DateTime(2026, 11, 23, 9, 15);
      final all = [
        for (var i = 0; i < 10; i++)
          candle(start.add(Duration(minutes: 5 * i)), 100.0 + i),
      ];
      expect(visibleSlice(all, 4, 0).map((c) => c.close), [106, 107, 108, 109]);
      expect(visibleSlice(all, 4, 3).map((c) => c.close), [103, 104, 105, 106]);
      // Scrolling past either end is clamped, never an error.
      expect(visibleSlice(all, 4, 99).first.close, 100);
      expect(visibleSlice(all, 4, -5).last.close, 109);
      // Fewer candles than the window: all of them.
      expect(visibleSlice(all, 50, 0).length, 10);
      expect(visibleSlice(const [], 4, 0), isEmpty);
    });

    test('priceRange adds a margin and widens a flat range', () {
      final t = DateTime(2026, 11, 23, 9, 15);
      final range = priceRange([candle(t, 100), candle(t, 110)]);
      expect(range.min, lessThan(98)); // lowest low (98) minus a margin
      expect(range.max, greaterThan(112)); // highest high (112) plus a margin

      final flat = priceRange([
        Candle(time: t, open: 50, high: 50, low: 50, close: 50),
      ]);
      expect(flat.max - flat.min, greaterThan(0.5));
    });

    group('withLivePrice', () {
      final now = DateTime(2026, 11, 23, 10, 3);
      // A 5-minute candle that started at 10:00 is the running one at 10:03.
      final running = candle(DateTime(2026, 11, 23, 10, 0), 100);
      final earlier = candle(DateTime(2026, 11, 23, 9, 55), 99);

      test('moves only the running candle and widens high and low', () {
        final result = withLivePrice([earlier, running], 105, '5minute', now);
        expect(result.first, same(earlier)); // history never changes
        expect(result.last.close, 105);
        expect(result.last.high, 105); // new high
        expect(result.last.low, running.low);
        expect(result.last.open, running.open);

        final down = withLivePrice([running], 90, '5minute', now);
        expect(down.last.low, 90);
      });

      test('leaves candles alone when nothing applies', () {
        final list = [earlier, running];
        expect(withLivePrice(list, null, '5minute', now), same(list));
        expect(withLivePrice(list, 0, '5minute', now), same(list));
        expect(withLivePrice(list, 105, 'weird', now), same(list));
        expect(withLivePrice(const [], 105, '5minute', now), isEmpty);
        // The newest candle is from yesterday: not the running bucket.
        final stale = [candle(DateTime(2026, 11, 20, 15, 25), 100)];
        expect(withLivePrice(stale, 105, '5minute', now), same(stale));
      });
    });

    test('time labels: clock time for intraday, date for daily', () {
      expect(chartTimeLabel(DateTime(2026, 11, 20, 9, 5), intraday: true),
          '09:05');
      expect(chartTimeLabel(DateTime(2026, 11, 20, 9, 5), intraday: false),
          '20 Nov');
    });
  });

  group('parsing and requests', () {
    test('a candle parses from epoch seconds and 4-decimal strings', () {
      final c = Candle.tryParse({
        'time': 1795146300,
        'open': '2690.1000',
        'high': '2700.0000',
        'low': '2673.4000',
        'close': '2695.5000',
        'volume': 46406,
      })!;
      expect(c.time.millisecondsSinceEpoch, 1795146300 * 1000);
      expect(c.open, 2690.1);
      expect(c.close, 2695.5);
      expect(c.volume, 46406);
      expect(c.isUp, isTrue);
    });

    test('bad candle rows are skipped, not crashes', () {
      expect(Candle.tryParse('nope'), isNull);
      expect(Candle.tryParse({'time': 1, 'open': 'x'}), isNull);
      expect(
          Candle.tryParse({'open': '1', 'high': '1', 'low': '1', 'close': '1'}),
          isNull);
    });

    test('chart settings come from the detail answer, with a safe default', () {
      final config = ChartConfig.fromInstrumentJson({
        'chart': {
          'intervals': ['5minute', 'day'],
          'session': '0915-1530',
        },
      });
      expect(config.intervals, ['5minute', 'day']);
      expect(ChartConfig.fromInstrumentJson({}).intervals,
          ChartConfig.standard.intervals);
    });

    test('day targets parse every level', () {
      final t = DayTargets.fromJson({
        'based_on': '2026-11-20',
        'pivot': '2700.00',
        'r1': '2730.00',
        'r2': '2760.00',
        'r3': '2780.00',
        's1': '2680.00',
        's2': '2650.00',
        's3': '2630.00',
      });
      expect(t.basedOn, '2026-11-20');
      expect(t.pivot, 2700);
      expect(t.r3, 2780);
      expect(t.s3, 2630);
    });

    test('the repository sends interval and YYYY-MM-DD dates', () async {
      late http.Request seen;
      final repo = ApiChartRepository(ApiClient(
        client: MockClient((request) async {
          seen = request;
          return http.Response(
            jsonEncode({
              'instrument_id': 2646,
              'interval': '5minute',
              'candles': [
                {
                  'time': 1795146300,
                  'open': '1.0000',
                  'high': '2.0000',
                  'low': '0.5000',
                  'close': '1.5000',
                  'volume': 10,
                },
                {'time': 'bad'},
              ],
            }),
            200,
          );
        }),
      ));

      final list = await repo.fetchCandles(
        token: 't',
        instrumentId: 2646,
        interval: '5minute',
        from: DateTime(2026, 11, 18),
        to: DateTime(2026, 11, 24),
      );

      expect(seen.url.path, endsWith('/instruments/2646/candles'));
      expect(seen.url.queryParameters['interval'], '5minute');
      expect(seen.url.queryParameters['from'], '2026-11-18');
      expect(seen.url.queryParameters['to'], '2026-11-24');
      expect(list.length, 1); // the bad row was skipped
    });

    test('no previous trading day gives null; other errors are rethrown',
        () async {
      ApiChartRepository repoAnswering(int status, Map<String, dynamic> body) =>
          ApiChartRepository(ApiClient(
            client: MockClient(
                (_) async => http.Response(jsonEncode(body), status)),
          ));

      final none = await repoAnswering(404, {
        'message': 'No previous trading day data for this instrument.',
        'reason': 'no_previous_day_data',
      }).fetchDayTargets(token: 't', instrumentId: 1);
      expect(none, isNull);

      expect(
        repoAnswering(500, {'message': 'boom'})
            .fetchDayTargets(token: 't', instrumentId: 1),
        throwsA(isA<ApiException>()),
      );
    });
  });

  group('on the detail page', () {
    late FakeChartRepository chart;
    late FakeReverbSocketService socket;

    Future<void> openDetail(
      WidgetTester tester, {
      FakeChartRepository? repo,
      Instrument? instrument,
    }) async {
      chart = repo ?? FakeChartRepository();
      socket = FakeReverbSocketService();
      final container = ProviderContainer(overrides: [
        ...loggedInAuthOverrides(),
        ...paperWalletOverrides(chart: chart, socket: socket),
      ]);
      addTearDown(container.dispose);
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await container.read(authProvider.notifier).restoreSession();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: InstrumentDetailScreen(
              instrument: instrument ?? testEquity(101, 'RELIANCE', price: 130),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('shows the interval chips and the newest candle',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(find.text('5m'), findsOneWidget);
      expect(find.text('15m'), findsOneWidget);
      expect(find.text('1D'), findsOneWidget);
      // The readout shows the newest candle (30 candles: closes 100…129),
      // with the live price (130 from the instrument) laid over it.
      expect(find.textContaining('C 130.00'), findsOneWidget);
      expect(chart.intervalsAsked, ['5minute']);
    });

    testWidgets('picking 1D asks the server for daily candles',
        (WidgetTester tester) async {
      await openDetail(tester);
      await tester.tap(find.text('1D'));
      await tester.pumpAndSettle();

      expect(chart.intervalsAsked.last, 'day');
      final days = chart.lastTo!.difference(chart.lastFrom!).inDays;
      expect(days, lessThanOrEqualTo(3650));
    });

    testWidgets('touch and hold reads one candle; release goes back',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(find.textContaining('hold to inspect'), findsOneWidget);

      final gesture = await tester.startGesture(
          tester.getCenter(find.byKey(const ValueKey('candle-chart'))));
      await tester.pump(const Duration(milliseconds: 700)); // long press
      await tester.pump();
      expect(find.textContaining('hold to inspect'), findsNothing);

      await gesture.up();
      await tester.pump();
      expect(find.textContaining('hold to inspect'), findsOneWidget);
    });

    testWidgets('dragging right scrolls back to older candles',
        (WidgetTester tester) async {
      // 120 five-minute candles: closes 100…219, more than one 75-candle view.
      await openDetail(
        tester,
        repo:
            FakeChartRepository(candles: runningCandles('5minute', count: 120)),
      );
      expect(find.textContaining('C 130.00'), findsOneWidget); // live price

      await tester.drag(
        find.byKey(const ValueKey('candle-chart')),
        const Offset(300, 0),
      );
      // Let the double-tap recognizer's short timer run out before the test ends.
      await tester.pump(const Duration(seconds: 1));

      // The readout now shows an older candle, not the newest one.
      expect(find.textContaining('C 130.00'), findsNothing);
      expect(find.textContaining('hold to inspect'), findsOneWidget);
    });

    testWidgets('a live tick moves the newest candle',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(find.textContaining('C 130.00'), findsOneWidget);

      socket.emit('paper-trading.prices.equity', 'prices.updated', {
        'prices': [
          {'id': 101, 'ltp': '131.50', 'ch': '1.50', 'chp': '1.15', 'oi': 0},
        ],
      });
      await tester.pump();
      await tester.pump();

      expect(find.textContaining('C 131.50'), findsOneWidget);
    });

    testWidgets('no candles draws an empty chart, not an error',
        (WidgetTester tester) async {
      await openDetail(tester, repo: FakeChartRepository(candles: const []));
      expect(find.text('No chart data yet for this period.'), findsOneWidget);
    });

    testWidgets('a failed candle request shows Retry, which recovers',
        (WidgetTester tester) async {
      final repo = FakeChartRepository()
        ..candlesError =
            const ApiException(statusCode: 500, message: 'Server error');
      await openDetail(tester, repo: repo);
      expect(find.text('Server error'), findsOneWidget);

      repo.candlesError = null;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();
      expect(find.textContaining('C 130.00'), findsOneWidget);
    });

    testWidgets("the Day's Targets card lists the ladder",
        (WidgetTester tester) async {
      await openDetail(tester);
      await tester.scrollUntilVisible(find.text("Day's Targets"), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.text('Based on 20 Nov'), findsOneWidget);
      expect(find.text('2730.00'), findsOneWidget); // R1
      expect(find.text('2700.00'), findsOneWidget); // pivot
      expect(find.text('2630.00'), findsOneWidget); // S3
      expect(find.textContaining('never place an order'), findsOneWidget);
    });

    testWidgets("no previous trading day says Day's Targets are not available",
        (WidgetTester tester) async {
      await openDetail(tester, repo: FakeChartRepository(targets: null));
      await tester.scrollUntilVisible(
          find.textContaining('not available yet'), 300,
          scrollable: find.byType(Scrollable).first);
      expect(find.textContaining('not available yet'), findsOneWidget);
    });

    testWidgets('the Levels switch can be turned off',
        (WidgetTester tester) async {
      await openDetail(tester);
      FilterChip chip() => tester.widget<FilterChip>(find.byType(FilterChip));
      expect(chip().selected, isTrue);
      await tester.tap(find.text('Levels'));
      await tester.pump();
      expect(chip().selected, isFalse);
    });

    testWidgets('a mock instrument without a server id keeps a placeholder',
        (WidgetTester tester) async {
      await openDetail(
        tester,
        instrument: const Instrument(
          symbol: 'TESTFUT',
          name: 'Test Future',
          price: 100,
          changeAmount: 1,
          changePercent: 1,
          high: 101,
          low: 99,
          prevClose: 99,
          segment: MarketSegment.futures,
        ),
      );
      expect(
          find.text('(available once this market goes live)'), findsOneWidget);
      expect(find.byType(InstrumentChart), findsNothing);
    });
  });
}
