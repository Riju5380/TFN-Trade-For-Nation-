import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/features/trading/models/instrument_model.dart';
import 'package:tfn/features/trading/providers/trading_enabled_provider.dart';
import 'package:tfn/features/trading/screens/market/instrument_detail_screen.dart';

/// Phase 1 has no order engine yet, so the instrument detail screen shows
/// Buy/Sell disabled with a "Trading opens soon" note — until
/// [tradingEnabledProvider] turns on (backend Phase 2).
void main() {
  const instrument = Instrument(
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

  /// Pumps the detail screen with trading switched [enabled] or not.
  Future<void> pumpDetail(WidgetTester tester, {required bool enabled}) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          if (enabled) tradingEnabledProvider.overrideWith((ref) => true),
        ],
        child: const MaterialApp(
          home: InstrumentDetailScreen(instrument: instrument),
        ),
      ),
    );
  }

  /// The BUY / SELL buttons' `onPressed`, which is `null` when disabled.
  VoidCallback? onPressedOf(WidgetTester tester, String label) {
    return tester
        .widget<ElevatedButton>(find.widgetWithText(ElevatedButton, label))
        .onPressed;
  }

  testWidgets('Phase 1 default: Buy and Sell are disabled with a note',
      (WidgetTester tester) async {
    await pumpDetail(tester, enabled: false);
    await tester.pumpAndSettle();

    expect(find.text('Trading opens soon'), findsOneWidget);
    expect(onPressedOf(tester, 'BUY'), isNull);
    expect(onPressedOf(tester, 'SELL'), isNull);
  });

  testWidgets('trading switched on: buttons enabled, note gone',
      (WidgetTester tester) async {
    await pumpDetail(tester, enabled: true);
    await tester.pumpAndSettle();

    expect(find.text('Trading opens soon'), findsNothing);
    expect(onPressedOf(tester, 'BUY'), isNotNull);
    expect(onPressedOf(tester, 'SELL'), isNotNull);
  });
}
