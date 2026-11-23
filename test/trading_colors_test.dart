import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/core/theme/trading_colors.dart';
import 'package:tfn/features/trading/utils/trade_format.dart';

/// Tests for the soft trading palette: it follows the theme's brightness, picks
/// gain/loss by sign, and is NOT the app's strong brand green and error red.
void main() {
  final lightScheme = ColorScheme.fromSeed(seedColor: Colors.green);
  final darkScheme = ColorScheme.fromSeed(
      seedColor: Colors.green, brightness: Brightness.dark);

  test('the palette follows the theme brightness', () {
    expect(TradingColors.forScheme(lightScheme), same(TradingColors.light));
    expect(TradingColors.forScheme(darkScheme), same(TradingColors.dark));
  });

  test('gain, loss and neutral are chosen by sign', () {
    const grey = Color(0xFF999999);
    final c = TradingColors.light;
    expect(c.forChange(1.5, grey), c.gain);
    expect(c.forChange(-0.01, grey), c.loss);
    expect(c.forChange(0, grey), grey);
    expect(c.forChange(null, grey), grey);
  });

  test('P&L colouring uses the soft palette, not the strong scheme colours',
      () {
    expect(pnlColor(10, lightScheme), TradingColors.light.gain);
    expect(pnlColor(-10, lightScheme), TradingColors.light.loss);
    expect(pnlColor(10, lightScheme), isNot(lightScheme.primary));
    expect(pnlColor(-10, lightScheme), isNot(lightScheme.error));
    expect(pnlColor(null, lightScheme), lightScheme.onSurfaceVariant);
  });

  test('buy and sell buttons keep readable text on their fill', () {
    for (final c in [TradingColors.light, TradingColors.dark]) {
      // WCAG-style contrast ratio; 3:1 is the floor for large bold text.
      double ratio(Color a, Color b) {
        final l1 = a.computeLuminance(), l2 = b.computeLuminance();
        final hi = l1 > l2 ? l1 : l2, lo = l1 > l2 ? l2 : l1;
        return (hi + 0.05) / (lo + 0.05);
      }

      expect(ratio(c.buy, c.onBuy), greaterThan(3.5));
      expect(ratio(c.sell, c.onSell), greaterThan(3.5));
    }
  });
}
