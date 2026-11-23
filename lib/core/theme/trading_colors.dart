import 'package:flutter/material.dart';

/// The colours that mean "up / buy" and "down / sell" in the trading screens.
///
/// WHY a separate set: the app's brand green and error red are strong colours,
/// and a market screen shows dozens of them at once — prices, changes, P&L,
/// Buy and Sell. Pure green and red there is tiring to look at and makes every
/// number shout. These are softened, warm tones (a sage green and a clay red)
/// that stay clearly "up" and "down" but sit calmly on the cream background,
/// the way Claude's own palette does. Meaning is never carried by colour alone:
/// every figure also has a `+` / `-` sign, and statuses have words.
///
/// One place so the list rows, the detail page, the ticket, the positions and
/// the chart agree, and so changing the look later is a one-file edit.
class TradingColors {
  /// Text and icon colour for a gain / an up move.
  final Color gain;

  /// Text and icon colour for a loss / a down move.
  final Color loss;

  /// Background of the BUY button and the buy toggle.
  final Color buy;

  /// Text on top of [buy].
  final Color onBuy;

  /// Background of the SELL button and the sell toggle.
  final Color sell;

  /// Text on top of [sell].
  final Color onSell;

  /// A faint wash of [gain] for chips and highlights.
  final Color gainTint;

  /// A faint wash of [loss] for chips and highlights.
  final Color lossTint;

  /// Constructs a [TradingColors].
  const TradingColors({
    required this.gain,
    required this.loss,
    required this.buy,
    required this.onBuy,
    required this.sell,
    required this.onSell,
    required this.gainTint,
    required this.lossTint,
  });

  /// The palette for the cream (light) theme.
  static const TradingColors light = TradingColors(
    gain: Color(0xFF4A7C57),
    loss: Color(0xFFB2574A),
    buy: Color(0xFF5B8766),
    onBuy: Color(0xFFFFFFFF),
    sell: Color(0xFFBE7260),
    onSell: Color(0xFFFFFFFF),
    gainTint: Color(0x1F4A7C57),
    lossTint: Color(0x1FB2574A),
  );

  /// The palette for the dark theme: lighter text, deeper buttons.
  static const TradingColors dark = TradingColors(
    gain: Color(0xFF8DB899),
    loss: Color(0xFFE09A8B),
    buy: Color(0xFF4B7A57),
    onBuy: Color(0xFFF2F7F3),
    sell: Color(0xFF9B5848),
    onSell: Color(0xFFFBF2EF),
    gainTint: Color(0x338DB899),
    lossTint: Color(0x33E09A8B),
  );

  /// The palette that matches [scheme]'s brightness.
  static TradingColors forScheme(ColorScheme scheme) =>
      scheme.brightness == Brightness.dark ? dark : light;

  /// The palette for the current theme of [context].
  static TradingColors of(BuildContext context) =>
      forScheme(Theme.of(context).colorScheme);

  /// [gain] for a positive [value], [loss] for a negative one, and [neutral]
  /// for zero or an unknown (`null`) value.
  Color forChange(double? value, Color neutral) {
    if (value == null || value == 0) return neutral;
    return value > 0 ? gain : loss;
  }
}
