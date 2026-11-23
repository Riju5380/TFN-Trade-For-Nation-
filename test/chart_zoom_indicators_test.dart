import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/auth/providers/auth_provider.dart';
import 'package:tfn/features/trading/screens/market/instrument_detail_screen.dart';
import 'package:tfn/features/trading/utils/chart_series.dart';
import 'package:tfn/features/trading/widgets/candle_chart_painter.dart';
import 'helpers/fake_auth.dart';
import 'helpers/fake_chart.dart';
import 'helpers/fake_paper_trading.dart';
import 'helpers/fake_paper_wallet.dart';

/// Tests for chart zoom (pinch, buttons, mouse wheel, double-tap) and for the
/// indicators (the sheet, the overlay lines, the RSI and MACD panels).
void main() {
  group('zoom maths', () {
    test('zooming in shows fewer candles, zooming out more, within limits', () {
      final zoomedIn = zoomViewport(
        count: 60,
        offset: 0,
        factor: 2,
        plotWidth: 300,
        focalX: 300,
        total: 100,
      );
      expect(zoomedIn.count, 30);

      // Cannot zoom in past the minimum…
      expect(
        zoomViewport(
          count: 12,
          offset: 0,
          factor: 10,
          plotWidth: 300,
          focalX: 300,
          total: 100,
        ).count,
        minVisibleCandles,
      );
      // …nor out past the data we have.
      expect(
        zoomViewport(
          count: 60,
          offset: 0,
          factor: 0.1,
          plotWidth: 300,
          focalX: 300,
          total: 100,
        ).count,
        100,
      );
    });

    test('the candle under the fingers stays under the fingers', () {
      // 60 candles over 300 px = 5 px each. Fingers at the LEFT edge: the
      // candle there is 60 candles from the right. After zooming to 30
      // candles (10 px each) it must still be at the left edge, so the view
      // has to scroll 30 candles back.
      final result = zoomViewport(
        count: 60,
        offset: 0,
        factor: 2,
        plotWidth: 300,
        focalX: 0,
        total: 200,
      );
      expect(result.count, 30);
      expect(result.offset, closeTo(30, 1e-9));
    });

    test('zooming around the newest candle does not scroll', () {
      final result = zoomViewport(
        count: 60,
        offset: 7,
        factor: 1.5,
        plotWidth: 300,
        focalX: 300,
        total: 200,
      );
      expect(result.offset, closeTo(7, 1e-9));
    });

    test('the scroll offset is clamped to the data', () {
      final result = zoomViewport(
        count: 60,
        offset: 40,
        factor: 0.5, // zoom out to 120 of only 130 candles
        plotWidth: 300,
        focalX: 0,
        total: 130,
      );
      expect(result.offset, lessThanOrEqualTo(130 - result.count));
      expect(result.offset, greaterThanOrEqualTo(0));
    });

    test('dragging right scrolls back, and stops at both ends', () {
      double pan(double offset, double dx) => panOffset(
            offset: offset,
            dx: dx,
            slotWidth: 5,
            count: 60,
            total: 100,
          );
      expect(pan(0, 50), 10); // 50 px / 5 px per candle
      expect(pan(35, 50), 40); // clamped: only 40 candles of history exist
      expect(pan(5, -50), 0); // clamped at the newest
    });
  });

  group('chart layout', () {
    test('a tall chart gives the volume bars and panels their full size', () {
      final layout = CandleChartPainter.layoutFor(700, 2);
      expect(layout.volumeHeight, CandleChartPainter.volumeHeight);
      expect(layout.panelHeight, CandleChartPainter.panelHeight);
      // Price area = what is left after the volume bars and two panels.
      expect(
        layout.priceBottom,
        700 -
            (CandleChartPainter.volumeHeight +
                CandleChartPainter.panelGap +
                2 *
                    (CandleChartPainter.panelHeight +
                        CandleChartPainter.panelGap)),
      );
    });

    test('a short chart (phone in landscape) protects the price area', () {
      // Found on a real emulator: with two indicator panels on a ~230 px chart
      // the price area used to shrink to a sliver.
      for (final panels in [0, 1, 2]) {
        final layout = CandleChartPainter.layoutFor(230, panels);
        expect(layout.priceBottom, greaterThanOrEqualTo(230 * 0.5));
        expect(layout.volumeHeight, greaterThan(0));
      }
    });

    test(
        'panels are dropped, not drawn unreadably small, when there is no room',
        () {
      final layout = CandleChartPainter.layoutFor(200, 2);
      expect(layout.panelHeight, 0);
      expect(layout.priceBottom, greaterThanOrEqualTo(100));
    });

    test('with no panels the layout is just price and volume', () {
      final layout = CandleChartPainter.layoutFor(400, 0);
      expect(layout.panelHeight, 0);
      expect(
          layout.priceBottom +
              CandleChartPainter.panelGap +
              layout.volumeHeight,
          closeTo(400, 1e-9));
    });
  });

  group('on the detail page', () {
    late FakeChartRepository chart;

    /// Opens the detail page of a share with 120 five-minute candles (closes
    /// 100…219), so there is more history than one 75-candle view.
    Future<void> openDetail(WidgetTester tester, {int candles = 120}) async {
      chart = FakeChartRepository(
        candles: runningCandles('5minute', count: candles),
      );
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
              // Live price equal to the last candle's close (100 + 119 = 219), so the
              // live merge keeps the series rising.
              instrument: testEquity(101, 'RELIANCE', price: 219),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    final area = find.byKey(const ValueKey('candle-chart'));

    /// What the painter was given: the chart's real drawing input.
    CandleChartPainter painter(WidgetTester tester) => tester
        .widget<CustomPaint>(
          find.descendant(of: area, matching: find.byType(CustomPaint)).first,
        )
        .painter! as CandleChartPainter;

    testWidgets('starts on a 75-candle view and the zoom buttons change it',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(painter(tester).candles.length, 75);
      expect(find.byTooltip('Fit chart'), findsNothing); // not zoomed yet

      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      final zoomedIn = painter(tester).candles.length;
      expect(zoomedIn, lessThan(75));
      expect(find.byTooltip('Fit chart'), findsOneWidget);

      await tester.tap(find.byTooltip('Zoom out'));
      await tester.tap(find.byTooltip('Zoom out'));
      await tester.pump();
      expect(painter(tester).candles.length, greaterThan(zoomedIn));

      await tester.tap(find.byTooltip('Fit chart'));
      await tester.pump();
      expect(painter(tester).candles.length, 75);
      expect(find.byTooltip('Fit chart'), findsNothing);
    });

    testWidgets(
        'spreading two fingers zooms in; pinching them together zooms out',
        (WidgetTester tester) async {
      await openDetail(tester);
      final centre = tester.getCenter(area);

      // Spread: two fingers start close and move apart.
      final a =
          await tester.startGesture(centre - const Offset(20, 0), pointer: 1);
      final b =
          await tester.startGesture(centre + const Offset(20, 0), pointer: 2);
      await a.moveBy(const Offset(-60, 0));
      await b.moveBy(const Offset(60, 0));
      await tester.pump();
      final afterSpread = painter(tester).candles.length;
      expect(afterSpread, lessThan(75));
      await a.up();
      await b.up();
      await tester.pump();

      // Pinch: two fingers start wide and move together.
      final c =
          await tester.startGesture(centre - const Offset(120, 0), pointer: 3);
      final d =
          await tester.startGesture(centre + const Offset(120, 0), pointer: 4);
      await c.moveBy(const Offset(80, 0));
      await d.moveBy(const Offset(-80, 0));
      await tester.pump();
      expect(painter(tester).candles.length, greaterThan(afterSpread));
      await c.up();
      await d.up();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('a pinch cannot zoom in past the minimum',
        (WidgetTester tester) async {
      await openDetail(tester);
      final centre = tester.getCenter(area);
      final a =
          await tester.startGesture(centre - const Offset(5, 0), pointer: 1);
      final b =
          await tester.startGesture(centre + const Offset(5, 0), pointer: 2);
      await a.moveBy(const Offset(-300, 0));
      await b.moveBy(const Offset(300, 0));
      await tester.pump();
      expect(painter(tester).candles.length, minVisibleCandles.round());
      await a.up();
      await b.up();
      await tester.pump(const Duration(seconds: 1));
    });

    testWidgets('the mouse wheel zooms', (WidgetTester tester) async {
      await openDetail(tester);
      final mouse = TestPointer(1, PointerDeviceKind.mouse);
      await tester.sendEventToBinding(mouse.hover(tester.getCenter(area)));
      await tester.sendEventToBinding(mouse.scroll(const Offset(0, -300)));
      await tester.pump();
      expect(painter(tester).candles.length, lessThan(75)); // scrolled up = in
    });

    testWidgets('double-tap fits the chart again', (WidgetTester tester) async {
      await openDetail(tester);
      await tester.tap(find.byTooltip('Zoom in'));
      await tester.pump();
      expect(painter(tester).candles.length, lessThan(75));

      await tester.tap(area);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(area);
      await tester.pump(const Duration(seconds: 1));
      expect(painter(tester).candles.length, 75);
    });

    testWidgets('the indicators sheet switches overlays and panels on and off',
        (WidgetTester tester) async {
      await openDetail(tester);
      expect(painter(tester).overlays, isEmpty);
      expect(painter(tester).panels, isEmpty);
      final heightBefore = tester.getSize(area).height;

      await tester.tap(find.text('Indicators'));
      await tester.pumpAndSettle();
      expect(find.text('SMA 20'), findsOneWidget);
      expect(find.text('Bollinger Bands 20, 2'), findsOneWidget);

      // An overlay is drawn ON the price: it adds a line, not a panel.
      await tester.tap(find.text('SMA 20'));
      await tester.pump();
      expect(painter(tester).overlays.length, 1);
      expect(painter(tester).panels, isEmpty);

      // Bollinger adds three lines (middle, upper, lower).
      await tester.tap(find.text('Bollinger Bands 20, 2'));
      await tester.pump();
      expect(painter(tester).overlays.length, 4);

      // RSI and MACD each get their own panel, and the chart grows taller.
      await tester.tap(find.text('RSI 14'));
      await tester.tap(find.text('MACD 12, 26, 9'));
      await tester.pump();
      expect(painter(tester).panels.length, 2);
      expect(painter(tester).panels.first.title, startsWith('RSI 14'));
      expect(painter(tester).panels.last.title, startsWith('MACD'));
      expect(tester.getSize(area).height, greaterThan(heightBefore));
      // On the tall detail page there is room, so no "hidden" note.
      expect(find.textContaining('hidden'), findsNothing);

      // Clear all.
      await tester.tap(find.text('Clear all'));
      await tester.pump();
      expect(painter(tester).overlays, isEmpty);
      expect(painter(tester).panels, isEmpty);
    });

    testWidgets('the Indicators button shows how many are on',
        (WidgetTester tester) async {
      await openDetail(tester);
      await tester.tap(find.text('Indicators'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('EMA 20'));
      await tester.tap(find.text('RSI 14'));
      await tester.pump();
      // The button behind the sheet now counts two.
      expect(find.text('Indicators (2)'), findsOneWidget);
    });

    testWidgets('the readout shows the indicator values for the newest candle',
        (WidgetTester tester) async {
      await openDetail(tester);
      await tester.tap(find.text('Indicators'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SMA 20'));
      await tester.pump();

      // Closes 100…219 with the live price 130 laid over the running candle…
      // so just check the line exists and carries a number.
      expect(find.textContaining('SMA 20 '), findsWidgets);
      final readout = find.textContaining(RegExp(r'SMA 20 \d+\.\d\d'));
      expect(readout, findsOneWidget);
    });

    testWidgets('the RSI panel title carries its latest value',
        (WidgetTester tester) async {
      await openDetail(tester);
      await tester.tap(find.text('Indicators'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('RSI 14'));
      await tester.pump();
      // A series that only rises has no losses at all, so RSI is exactly 100.
      expect(
        painter(tester).panels.single.title,
        matches(RegExp(r'RSI 14\s+100\.0')),
      );
      expect(painter(tester).panels.single.fixedRange, (min: 0, max: 100));
    });
  });
}
