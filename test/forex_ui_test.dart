import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tfn/app.dart';

/// Automated widget test for Phase 1 Forex Trading UI.
void main() {
  testWidgets('Forex watchlist, detail view, and order entry bottom sheet test',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: TfnApp(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. Switch to Forex tab
    await tester.tap(find.text('Forex'));
    await tester.pumpAndSettle();

    // 2. Verify currency pairs are displayed in watchlist
    expect(find.text('USD/INR'), findsOneWidget);
    expect(find.text('EUR/USD'), findsOneWidget);
    expect(find.text('GBP/USD'), findsOneWidget);

    // 3. Tap USD/INR to open ForexDetailScreen
    await tester.tap(find.text('USD/INR'));
    await tester.pumpAndSettle();

    // Verify detail screen components
    expect(find.text('US Dollar / Indian Rupee'), findsOneWidget);
    expect(find.text('High'), findsOneWidget);
    expect(find.text('Low'), findsOneWidget);
    expect(find.text('(TradingView integration — Phase 5)'), findsOneWidget);

    // 4. Tap BUY button to open ForexOrderSheet
    await tester.tap(find.widgetWithText(ElevatedButton, 'BUY'));
    await tester.pumpAndSettle();

    // Verify order sheet options
    expect(find.text('Intraday (MIS)'), findsOneWidget);
    expect(find.text('Order Type'), findsOneWidget);

    // 5. Select Bracket Order (BO / Robo)
    await tester.tap(find.text('Market (Instant LTP)'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Bracket Order (BO / Robo)').last);
    await tester.pumpAndSettle();

    // Verify target and stop loss fields are displayed
    expect(find.text('Target Price (₹)'), findsOneWidget);
    expect(find.text('Stop Loss (₹)'), findsOneWidget);

    // 6. Scroll and tap PLACE BUY ORDER button
    final placeOrderFinder = find.text('PLACE BUY ORDER');
    await tester.ensureVisible(placeOrderFinder);
    await tester.tap(placeOrderFinder);
    await tester.pumpAndSettle();

    // Verify summary dialog
    expect(find.text('BUY Order Placed (Demo)'), findsOneWidget);

    // Dismiss dialog
    await tester.tap(find.text('OK'));
    await tester.pumpAndSettle();
  });
}
