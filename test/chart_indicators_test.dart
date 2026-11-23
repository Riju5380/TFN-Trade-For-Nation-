import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/trading/models/candle_model.dart';
import 'package:tfn/features/trading/models/indicator_settings_model.dart';
import 'package:tfn/features/trading/utils/chart_series.dart';
import 'package:tfn/features/trading/utils/indicators.dart';

/// Tests for the indicator maths. The expected numbers are worked out by hand in
/// the comments, so a mistake in a formula cannot hide behind a test that just
/// repeats the code.
void main() {
  Candle candleAt(int i, double close) => Candle(
        time: DateTime(2026, 11, 23, 9, 15).add(Duration(minutes: 5 * i)),
        open: close,
        high: close,
        low: close,
        close: close,
      );

  List<Candle> candlesOf(List<double> closes) =>
      [for (var i = 0; i < closes.length; i++) candleAt(i, closes[i])];

  group('sma', () {
    test('averages the last N values and leaves the warm-up empty', () {
      // (1+2+3)/3 = 2, (2+3+4)/3 = 3, (3+4+5)/3 = 4
      expect(sma([1, 2, 3, 4, 5], 3), [null, null, 2, 3, 4]);
    });

    test('a period of 1 is the values themselves', () {
      expect(sma([4, 8, 6], 1), [4, 8, 6]);
    });

    test('too little data gives no values, never an error', () {
      expect(sma([1, 2], 3), [null, null]);
      expect(sma(const [], 3), isEmpty);
    });
  });

  group('ema', () {
    test('starts from the simple average and then weights recent values', () {
      // period 3 → k = 2/(3+1) = 0.5. Seed (idx 2) = (10+20+30)/3 = 20.
      // idx 3: 40·0.5 + 20·0.5 = 30.   idx 4: 20·0.5 + 30·0.5 = 25.
      final result = ema([10, 20, 30, 40, 20], 3);
      expect(result[0], isNull);
      expect(result[1], isNull);
      expect(result[2], 20);
      expect(result[3], 30);
      expect(result[4], 25);
    });

    test('a constant series stays constant', () {
      expect(ema([5, 5, 5, 5, 5], 3).last, 5);
    });
  });

  group('bollinger', () {
    test('bands sit 2 standard deviations either side of the average', () {
      // values 1,2,3: mean 2, deviations 1,0,1 → population variance 2/3,
      // std = 0.81650, so upper = 2 + 2·0.81650 = 3.63299.
      final bands = bollinger([1, 2, 3], period: 3);
      expect(bands.mid[2], 2);
      expect(bands.upper[2], closeTo(3.63299, 1e-4));
      expect(bands.lower[2], closeTo(0.36701, 1e-4));
      expect(bands.upper[1], isNull); // warm-up
    });

    test('a flat price has bands equal to the average', () {
      final bands = bollinger([7, 7, 7, 7], period: 3);
      expect(bands.upper[3], 7);
      expect(bands.lower[3], 7);
    });
  });

  group('rsi', () {
    test('only rising prices give 100, only falling give 0, flat gives 50', () {
      final up = [for (var i = 0; i < 20; i++) 100.0 + i];
      final down = [for (var i = 0; i < 20; i++) 100.0 - i];
      final flat = List<double>.filled(20, 100);
      expect(rsi(up).last, 100);
      expect(rsi(down).last, 0);
      expect(rsi(flat).last, 50);
    });

    test('matches a hand calculation with Wilder smoothing', () {
      // period 2 on 1,2,1,2 → changes +1, −1, +1.
      // idx 2: avg gain (1+0)/2 = 0.5, avg loss (0+1)/2 = 0.5 → RSI 50.
      // idx 3: gain (0.5·1+1)/2 = 0.75, loss (0.5·1+0)/2 = 0.25 → RS 3 → RSI 75.
      final result = rsi([1, 2, 1, 2], period: 2);
      expect(result[0], isNull);
      expect(result[1], isNull);
      expect(result[2], closeTo(50, 1e-9));
      expect(result[3], closeTo(75, 1e-9));
    });

    test('needs more than the period to produce anything', () {
      expect(rsi([1, 2, 3], period: 14).every((v) => v == null), isTrue);
    });
  });

  group('macd', () {
    test('warm-up: the line starts at the slow period, the signal later', () {
      final values = [for (var i = 0; i < 50; i++) 100.0 + i];
      final result = macd(values);
      expect(result.macd.indexWhere((v) => v != null), 25); // slow 26 → idx 25
      expect(result.signal.indexWhere((v) => v != null), 33); // 25 + 9 − 1
      expect(result.histogram.indexWhere((v) => v != null), 33);
    });

    test('a flat price gives zero everywhere', () {
      final result = macd(List<double>.filled(50, 100));
      expect(result.macd.last, 0);
      expect(result.signal.last, 0);
      expect(result.histogram.last, 0);
    });

    test('a steadily rising price has a positive MACD line', () {
      final values = [for (var i = 0; i < 60; i++) 100.0 + i * 2];
      expect(macd(values).macd.last!, greaterThan(0));
    });
  });

  group('computeIndicators', () {
    final candles = candlesOf([for (var i = 0; i < 40; i++) 100.0 + i]);

    test('computes only what is switched on', () {
      final result = computeIndicators(
        candles,
        const IndicatorSettings(sma: true, rsi: true),
      );
      expect(result.sma20, isNotNull);
      expect(result.rsi14, isNotNull);
      expect(result.ema20, isNull);
      expect(result.bollingerMid, isNull);
      expect(result.macdLine, isNull);
      expect(result.sma20!.length, candles.length);
    });

    test('nothing on, or no candles, computes nothing', () {
      expect(
          computeIndicators(candles, const IndicatorSettings()).sma20, isNull);
      expect(
        computeIndicators(const [], const IndicatorSettings(sma: true)).sma20,
        isNull,
      );
    });

    test('a slice lines up with the visible candles', () {
      final result = computeIndicators(
        candles,
        const IndicatorSettings(sma: true),
      );
      final visible = visibleSlice(candles, 10, 5);
      final slice = sliceSeries(result.sma20!, 10, 5);
      expect(slice.length, visible.length);
      // The SMA of the last visible candle equals the SMA at that candle's
      // position in the full series.
      final lastIndex = candles.indexOf(visible.last);
      expect(slice.last, result.sma20![lastIndex]);
    });
  });

  group('IndicatorSettings', () {
    test('counts active indicators and the panels they need', () {
      const none = IndicatorSettings();
      expect(none.isEmpty, isTrue);
      expect(none.panelCount, 0);

      const some = IndicatorSettings(sma: true, rsi: true, macd: true);
      expect(some.activeCount, 3);
      expect(some.panelCount, 2); // RSI and MACD each get a panel
      expect(some.copyWith(rsi: false).panelCount, 1);
      expect(some.copyWith(sma: false), isNot(some));
      expect(some, const IndicatorSettings(sma: true, rsi: true, macd: true));
    });
  });
}
